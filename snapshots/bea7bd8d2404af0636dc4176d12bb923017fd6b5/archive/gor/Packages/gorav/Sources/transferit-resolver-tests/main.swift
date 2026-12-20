import Foundation
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
import GorAVCore

// M2-a witness: the transfer.it share-page resolver.
//
// Leg 1 is pure: the fetch is injected, so the extraction and admission vectors need no
// network. Leg 2 starts a real local HTTP server and drives the resolver's own transport
// (liveFetch) against it, so the socket path is exercised without reaching the internet.
//
// What the rule cannot catch is pinned by V9 and V10 rather than described in prose: with
// no chain probe the resolver cannot see where the media URL redirects, and with a probe it
// only requires the chain to END on the host the page named.

var pass = 0, fail = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    if ok { pass += 1 } else { fail += 1; print("FAIL \(name)\(info.isEmpty ? "" : " [\(info)]")") }
}

func body(_ html: String) -> (URL) async throws -> (Int, Data) {
    { _ in (200, Data(html.utf8)) }
}

// V1: a share page naming a CDN host, not transfer.it. This is the case the first draft
// rejected; it must resolve.
let v1HTML = """
<html><head><meta property="og:video" content="https://cdn.example.net/v/abc123.mp4"></head></html>
"""
let v1 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123", fetch: body(v1HTML))
check("V1 share page naming a CDN media host resolves",
      v1 == .media(URL(string: "https://cdn.example.net/v/abc123.mp4")!), "\(v1)")

// V2: JSON field with escaped slashes, the shape a player config usually carries.
let v2HTML = """
<script>window.__DATA__ = {"download_url":"https:\\/\\/files.example.org\\/x\\/film.mkv","other":1};</script>
"""
let v2 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123", fetch: body(v2HTML))
check("V2 JSON download_url with escaped slashes resolves",
      v2 == .media(URL(string: "https://files.example.org/x/film.mkv")!), "\(v2)")

// V3: plain anchor with a media extension.
let v3HTML = #"<a class="dl" href="https://dl.example.com/get/movie.webm">download</a>"#
let v3 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123", fetch: body(v3HTML))
check("V3 anchor href with a media extension resolves",
      v3 == .media(URL(string: "https://dl.example.com/get/movie.webm")!), "\(v3)")

// V4: a page with nothing media-shaped.
let v4 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123",
                                               fetch: body("<html><body>expired</body></html>"))
check("V4 page with no media URL is refused", v4 == .refused(.noMediaURL), "\(v4)")

// V5: http media is refused, https is required.
let v5HTML = #"<a href="http://cdn.example.net/a.mp4">x</a>"#
let v5 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123", fetch: body(v5HTML))
check("V5 plain-http media URL is refused", v5 == .refused(.mediaNotHTTPS), "\(v5)")

// V6: the input is not a share link.
let v6 = await TransferITShareResolver.resolve("https://www.transfer.it/t/xyz", fetch: body(v1HTML))
check("V6 subdomain link is not a share page", v6 == .refused(.notSharePage), "\(v6)")

// V7: an oversized page is refused unread.
let v7 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123") { _ in
    (200, Data(repeating: 0x41, count: TransferITShareResolver.maxPageBytes + 1))
}
check("V7 oversized page is refused", v7 == .refused(.pageTooLarge), "\(v7)")

// V8: a non-200 answer is a fetch failure, not an empty page.
let v8 = await TransferITShareResolver.resolve("https://transfer.it/t/AbCdEf123") { _ in (403, Data()) }
check("V8 non-200 is refused as a fetch failure", v8 == .refused(.fetchFailed), "\(v8)")

// V9: chain probe ends on a host the page did not name -> refused. This is the only bound
// the resolver has on where a named URL may actually land.
let v9 = await TransferITShareResolver.resolve(
    "https://transfer.it/t/AbCdEf123",
    fetch: body(v1HTML),
    probeChain: { _ in [URL(string: "https://cdn.example.net/v/abc123.mp4")!,
                        URL(string: "https://elsewhere.invalid/abc123.mp4")!] })
check("V9 chain ending off the named host is refused", v9 == .refused(.chainLeftNamedHost), "\(v9)")

// V10: chain probe ends on the named host (or its subdomain) -> resolves.
let v10 = await TransferITShareResolver.resolve(
    "https://transfer.it/t/AbCdEf123",
    fetch: body(v1HTML),
    probeChain: { _ in [URL(string: "https://cdn.example.net/v/abc123.mp4")!,
                        URL(string: "https://edge.cdn.example.net/v/abc123.mp4")!] })
check("V10 chain ending on a subdomain of the named host resolves",
      v10 == .media(URL(string: "https://cdn.example.net/v/abc123.mp4")!), "\(v10)")

// V11: the share-link shape check itself (mirrors OpenURLRouter, so the two cannot drift).
check("V11a well-formed id accepted", TransferITShareResolver.shareID(of: "https://transfer.it/t/AbC-1_2") == "AbC-1_2")
check("V11b query string rejected", TransferITShareResolver.shareID(of: "https://transfer.it/t/AbC?x=1") == nil)
check("V11c userinfo rejected", TransferITShareResolver.shareID(of: "https://u:p@transfer.it/t/AbC") == nil)
check("V11d extra path segment rejected", TransferITShareResolver.shareID(of: "https://transfer.it/t/AbC/extra") == nil)

// MARK: - leg 2: the real transport against a local server

func reap(_ p: Process) {
    if p.isRunning { kill(p.processIdentifier, SIGKILL) }
    p.waitUntilExit()
}

let tmp = NSTemporaryDirectory() + "transferit-\(UUID().uuidString)"
try! FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)
let serverPy = tmp + "/server.py"
let portFile = tmp + "/port"
let script = """
import http.server, sys, threading
portfile = sys.argv[1]
SHARE = b'''<html><head><meta property="og:video" content="https://cdn.example.net/v/live.mp4"></head></html>'''
EMPTY = b'<html><body>nothing here</body></html>'
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/t/'):
            body = SHARE
            self.send_response(200)
        else:
            body = EMPTY
            self.send_response(404)
        self.send_header('Content-Type', 'text/html')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a): pass
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H)
with open(portfile, 'w') as fh: fh.write(str(srv.server_address[1]))
srv.serve_forever()
"""
try! script.write(toFile: serverPy, atomically: true, encoding: .utf8)
let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
proc.arguments = [serverPy, portFile]
try! proc.run()
var port: String? = nil
for _ in 0..<200 {
    if let p = try? String(contentsOfFile: portFile, encoding: .utf8), !p.isEmpty {
        port = p.trimmingCharacters(in: .whitespacesAndNewlines); break
    }
    try? await Task.sleep(nanoseconds: 50_000_000)
}
guard let port else {
    reap(proc)
    print("FAIL S0 local server started")
    print("TRANSFERIT_RESOLVER_FAIL pass=\(pass) fail=\(fail + 1)")
    exit(1)
}
check("S0 local server started on 127.0.0.1:\(port)", true)

let pageURL = URL(string: "http://127.0.0.1:\(port)/t/AbCdEf123")!
let live = await TransferITShareResolver.resolve(pageURL: pageURL, fetch: { try await TransferITShareResolver.liveFetch($0) })
check("S1 liveFetch reads the page and resolves the CDN URL",
      live == TransferITShareResolver.Outcome.media(URL(string: "https://cdn.example.net/v/live.mp4")!), "\(live)")

let missing = URL(string: "http://127.0.0.1:\(port)/nope")!
let liveMissing = await TransferITShareResolver.resolve(pageURL: missing, fetch: { try await TransferITShareResolver.liveFetch($0) })
check("S2 liveFetch 404 is a fetch failure", liveMissing == TransferITShareResolver.Outcome.refused(.fetchFailed), "\(liveMissing)")

reap(proc)

print("TRANSFERIT_RESOLVER_\(fail == 0 ? "PASS" : "FAIL") pass=\(pass) fail=\(fail)")
exit(fail == 0 ? 0 : 1)
