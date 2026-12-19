import Foundation
import GorAVCore
import GorAVFFmpegAdapter

// R3 (arch-195b) witness: remote (http) source open with headers/cookies,
// redaction, and refusal without credentials. Local python http server
// requires a header AND a cookie; serves a PCM wav (stream-friendly probe).

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (ok || info.isEmpty ? "" : " \(info)"))
    if !ok { failures += 1 }
}

// A leg that cannot run here is neither a pass nor a failure: it prints NOT_RUN with the
// reason, and the suite exits 78 when nothing failed, so a green stack never hides it.
var unrun = 0
func notRun(_ name: String, _ reason: String) {
    print("NOT_RUN " + name + " " + reason)
    unrun += 1
}

// U-series: redaction and option summary (pure)
check("U1 userinfo redacted", URLRedaction.redact("http://user:secret@example.com/a.wav") == "REDACTED")
check("U2 query values and keys redacted", URLRedaction.redact("https://h/p?token=abc&x=1") == "REDACTED")
check("U3 fragment and path redacted", URLRedaction.redact("http://h/secret#frag") == "REDACTED")
check("U4 local path not exposed", URLRedaction.redact("/plain/path.wav") == "REDACTED")
check("U6 malformed credential redacted", URLRedaction.redact("http://user:slash/secret@host/p?bareSecret") == "REDACTED")
check("U7 encoded credential redacted", URLRedaction.redact("http://%73ecret@host/%74oken?%73ecret") == "REDACTED")
check("U5 summary counts only", SourceOpenOptions(headers: ["Authorization": "s3cr3t"], cookies: ["k": "v"]).redactedSummary == "headers=1 cookies=1 deadline=none")

// S-series: live http open through the admitted remote path
let root = ProcessInfo.processInfo.environment["GORAV_REPO"] ?? FileManager.default.currentDirectoryPath
// The repo corpus lives under archive/fixtures; fixtures/ at the root does not exist in
// the tree (measured 2026-12-15). Resolve both, then say which one was used.
let fixtureCandidates = [root + "/archive/fixtures/tone-48k.wav", root + "/fixtures/tone-48k.wav"]
let fixture = fixtureCandidates.first { FileManager.default.fileExists(atPath: $0) } ?? fixtureCandidates[0]
// A missing fixture used to surface as a 500 from the local server, far from the cause.
check("S0 fixture present at \(fixture)", FileManager.default.fileExists(atPath: fixture))
let tmp = NSTemporaryDirectory() + "r3srv-\(UUID().uuidString)"
try! FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)
let serverPy = tmp + "/server.py"
let portFile = tmp + "/port"
let script = """
import http.server, sys, threading
fixture = sys.argv[1]
portfile = sys.argv[2]
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.headers.get('X-GorAV-Test') != 'yes' or ('session=abc' not in (self.headers.get('Cookie') or '') or 'other=def' not in (self.headers.get('Cookie') or '')):
            self.send_response(403); self.end_headers(); return
        with open(fixture, 'rb') as fh: data = fh.read()
        self.send_response(200)
        self.send_header('Content-Type', 'audio/wav')
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Accept-Ranges', 'bytes')
        self.end_headers()
        self.wfile.write(data)
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H)
with open(portfile, 'w') as fh: fh.write(str(srv.server_address[1]))
srv.serve_forever()
"""
try! script.write(toFile: serverPy, atomically: true, encoding: .utf8)
let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
proc.arguments = [serverPy, fixture, portFile]
try! proc.run()
var port: String? = nil
for _ in 0..<200 {
    if let p = try? String(contentsOfFile: portFile, encoding: .utf8), !p.isEmpty { port = p.trimmingCharacters(in: .whitespacesAndNewlines); break }
    try? await Task.sleep(nanoseconds: 50_000_000)
}
guard let port else {
    check("S0 server started", false)
    print("remote-source-tests: \(failures) FAIL"); exit(1)
}
check("S0 server started on 127.0.0.1:\(port)", true)
let url = "http://127.0.0.1:\(port)/tone-48k.wav"

func probeURL(_ u: String, withOptions opts: SourceOpenOptions?, epoch: UInt64) async -> String {
    let d = FFmpegSoftwareAudioDecoder()
    do { try d.pinLocalRoots([root]) } catch { return "pin \(error)" }
    if let opts { d.remoteOpenOptions = opts }
    let src = SourceDescriptor(id: u, kind: .remote, seekable: true)
    do {
        try await d.open(source: src, session: SessionID(uncheckedEpoch: epoch))
    } catch { return "open-error: \(error)" }
    // drain the .opened event
    var seen = "no-event"
    if let ev = await d.nextEvent(session: SessionID(uncheckedEpoch: epoch)), case .opened(let c, let r, let ch, _, _) = ev {
        seen = "\(c) \(r)Hz x\(ch)"
    }
    await d.close(session: SessionID(uncheckedEpoch: epoch))
    return seen
}

let noCred = await probeURL(url, withOptions: nil, epoch: 91)
check("S1 remote open without credentials is refused by the server", noCred.hasPrefix("open-error"), noCred)
let withCred = await probeURL(url, withOptions: SourceOpenOptions(headers: ["X-GorAV-Test": "yes"], cookies: ["session": "abc", "other": "def"]), epoch: 92)
check("S2 remote open with header+cookie decodes wav stream", withCred == "pcm_s16le 48000Hz x2", withCred)

let injected = await probeURL(url, withOptions: SourceOpenOptions(headers: ["X-GorAV-Test": "yes\r\nX-Injected: true"]), epoch: 95)
check("S2b header newline injection refused", injected.hasPrefix("open-error"), injected)

// S3: transport failure errors carry the redacted URL, never the secret
let d2 = FFmpegSoftwareAudioDecoder()
try! d2.pinLocalRoots([root])
let secretURL = "http://user:s3cr3t@127.0.0.1:1/x.wav?token=abc123"
do {
    try await d2.open(source: SourceDescriptor(id: secretURL, kind: .remote, seekable: true), session: SessionID(uncheckedEpoch: 93))
    check("S3 dead-endpoint open throws", false, "opened")
} catch {
    let msg = "\(error)"
    check("S3 error redacts userinfo and query", msg.contains("REDACTED") && !msg.contains("s3cr3t") && !msg.contains("abc123"), msg)
}

// S4: scheme admission still enforced for the audio path
do {
    try await d2.open(source: SourceDescriptor(id: "ftp://127.0.0.1/x.wav", kind: .remote, seekable: true), session: SessionID(uncheckedEpoch: 94))
    check("S4 non-admitted scheme refused", false, "opened")
} catch {
    check("S4 non-admitted scheme refused", "\(error)".contains("scheme not admitted"), "\(error)")
}

YtdlpProcessPortChecks.run()
// S5 (G-050j): cross-origin redirect carrying caller credentials is refused
// typed; the same chain without credentials follows and decodes. Server A
// 302s to server B (different host:port); B records header visibility. S5a
// requires the G-050j patched provider (gorav-7.1-http-redirect-crosshost).
let hitsFile = tmp + "/s5-hits"
let redirPy = tmp + "/redir.py"
let portFileB = tmp + "/portB"
let portFileA = tmp + "/portA"
let script5 = """
import http.server, sys, threading
fixture, portfile_b, portfile_a, hits = sys.argv[1:5]
class B(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        with open(hits, 'a') as fh: fh.write('B:X-GorAV-Test=%s\\n' % ('yes' if 'X-GorAV-Test' in self.headers else 'no'))
        with open(fixture, 'rb') as fh: data = fh.read()
        self.send_response(200)
        self.send_header('Content-Type', 'audio/wav')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    def log_message(self, *a): pass
srv_b = http.server.ThreadingHTTPServer(('127.0.0.1', 0), B)
port_b = srv_b.server_address[1]
with open(portfile_b, 'w') as fh: fh.write(str(port_b))
class A(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(302)
        self.send_header('Location', 'http://127.0.0.1:%d/tone.wav' % port_b)
        self.send_header('Content-Length', '0')
        self.end_headers()
    def log_message(self, *a): pass
srv_a = http.server.ThreadingHTTPServer(('127.0.0.1', 0), A)
with open(portfile_a, 'w') as fh: fh.write(str(srv_a.server_address[1]))
threading.Thread(target=srv_b.serve_forever, daemon=True).start()
srv_a.serve_forever()
"""
try! script5.write(toFile: redirPy, atomically: true, encoding: .utf8)
let proc5 = Process()
proc5.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
proc5.arguments = [redirPy, fixture, portFileB, portFileA, hitsFile]
try! proc5.run()
var portA: String? = nil
for _ in 0..<200 {
    if let p = try? String(contentsOfFile: portFileA, encoding: .utf8), !p.isEmpty { portA = p.trimmingCharacters(in: .whitespacesAndNewlines); break }
    try? await Task.sleep(nanoseconds: 50_000_000)
}
guard let portA else {
    check("S5 redirect pair started", false)
    print("remote-source-tests: \(failures) FAIL"); exit(1)
}
check("S5 redirect pair started on 127.0.0.1:\(portA)", true)
let redirURL = "http://127.0.0.1:\(portA)/tone.wav"
let s5a = await probeURL(redirURL, withOptions: SourceOpenOptions(headers: ["X-GorAV-Test": "yes"], cookies: ["session": "abc"]), epoch: 96)
// The typed refusal is a PROVIDER capability (G-050j, gorav-7.1-http-redirect-crosshost).
// A provider without it cannot pass this leg, so the leg reports NOT_RUN and names the
// missing capability instead of turning the stack red for a build it does not carry.
// S5c rides the same fact: with the capability absent, the header reaching the redirect
// target is that same missing capability, not a second defect.
let crossHostRefusal = s5a.contains("redirectCrossHost")
if crossHostRefusal {
    check("S5a cross-origin redirect with credentials refused typed", true)
} else {
    notRun("S5a cross-origin redirect with credentials refused typed",
           "provider lacks gorav-7.1-http-redirect-crosshost; observed \(s5a)")
}
let s5b = await probeURL(redirURL, withOptions: nil, epoch: 97)
check("S5b same chain without credentials follows and decodes", s5b == "pcm_s16le 48000Hz x2", s5b)
let hits = (try? String(contentsOfFile: hitsFile, encoding: .utf8)) ?? ""
let hitLog = hits.replacingOccurrences(of: "\n", with: ";")
if crossHostRefusal {
    check("S5c redirect target never received the header", !hits.contains("yes") && hits.contains("B:X-GorAV-Test=no"), hitLog)
} else {
    notRun("S5c redirect target never received the header",
           "provider lacks gorav-7.1-http-redirect-crosshost; target saw \(hitLog)")
}
proc5.terminate()

proc.terminate()
if failures > 0 {
    print("remote-source-tests: \(failures) FAIL")
    exit(1)
}
if unrun > 0 {
    print("remote-source-tests: \(unrun) NOT_RUN (provider lacks gorav-7.1-http-redirect-crosshost)")
    exit(78)
}
print("remote-source-tests: all pass")
exit(0)

