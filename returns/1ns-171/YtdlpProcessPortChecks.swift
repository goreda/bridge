// 1ns-171: port of the returns/in2-58 main.swift checks (ytdlp-process-tests,
// G-050f) into the existing gorav remote-source-tests target. Verdicts go
// through the target's own check(name, ok[, info]). The modules under test
// are the PRODUCT files YtdlpProcessSource.swift and LabYtdlpAdapter.swift
// (GorAVPlaybackCore), reached by import; no product file is changed or
// copied. One manifest line is needed: remote-source-tests gains the
// GorAVPlaybackCore dependency (returned here as a whole Package.swift).
// Linux only, as in the source host; on macOS the run prints NOT_RUN.
import Foundation
import GorAVCore
import GorAVPlaybackCore
#if os(Linux)
import Glibc

enum YtdlpProcessPortChecks {
    static func run() {
#if os(Linux)
        final class Counter: @unchecked Sendable { var pass = 0; var fail = 0; var scriptNo = 0 }
        let counter = Counter()

        let tmp = NSTemporaryDirectory() + "ytdlp-process-tests-\(getpid())-\(UInt32.random(in: 0...UInt32.max))"
        try! FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: tmp) }

        /// Writes an executable sh script with an absolute path and returns that path.
        func fake(_ body: String) -> String {
            counter.scriptNo += 1
            let path = "\(tmp)/fake\(counter.scriptNo).sh"
            try! ("#!/bin/sh\n" + body + "\n").write(toFile: path, atomically: true, encoding: .utf8)
            chmod(path, 0o755)
            return path
        }
        func read(_ path: String) -> String { (try? String(contentsOfFile: path, encoding: .utf8)) ?? "" }
        func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }

        let goodJSON = #"{"title":"t","url":"https://example.invalid/v.mp4","vcodec":"avc1","acodec":"mp4a","height":720}"#
        let videoURL = "https://example.invalid/watch?v=1"

        /// Runs resolve; returns (kind or nil on success, resolved or nil, seconds).
        func run(_ exe: String, url: String = videoURL, cookies: String? = nil, maxHeight: Int = 1080,
                 timeout: Double = 10, cancel: YtdlpProcessCancellation = .init()) -> (kind: String?, res: LabYtdlp.Resolved?, secs: Double) {
            let t0 = Date()
            do {
                let r = try YtdlpProcessSource.resolve(url: url, executable: exe, cookiesFile: cookies, maxHeight: maxHeight, timeout: timeout, cancellation: cancel)
                return (nil, r, Date().timeIntervalSince(t0))
            } catch let e as LabYtdlpError {
                return (e.kind, nil, Date().timeIntervalSince(t0))
            } catch {
                return ("OTHER:\(error)", nil, Date().timeIntervalSince(t0))
            }
        }
        func alive(_ pid: Int32) -> Bool {
            // A zombie counts as gone (it is dead, just not reaped by its new parent).
            let stat = read("/proc/\(pid)/stat")
            if stat.isEmpty { return false }
            if let r = stat.range(of: ") ") { return !stat[r.upperBound...].hasPrefix("Z") }
            return kill(pid, 0) == 0
        }
        func waitGone(_ pid: Int32, upTo: Double = 3) -> Bool {
            let t0 = Date()
            while Date().timeIntervalSince(t0) < upTo { if !alive(pid) { return true }; usleep(50_000) }
            return !alive(pid)
        }

        // ---- success and argv ----
        do {
            let args = "\(tmp)/args1.txt", stdinMark = "\(tmp)/stdin1.txt"
            let exe = fake("printf '%s\\n' \"$@\" > '\(args)'\nif read x; then echo more > '\(stdinMark)'; else echo eof > '\(stdinMark)'; fi\necho '\(goodJSON)'")
            let r = run(exe)
            check("success: no error", r.kind == nil)
            check("success: returns the URL", r.res?.videoUrl == "https://example.invalid/v.mp4")
            check("success: title, height, codecs", r.res?.title == "t" && r.res?.height == 720 && r.res?.vcodec == "avc1" && r.res?.acodec == "mp4a")
            let a = read(args).split(separator: "\n").map(String.init)
            check("argv: -J --no-playlist present, url after --", a.contains("-J") && a.contains("--no-playlist") && a.suffix(2) == ["--", videoURL])
            check("argv: height cap in format string", a.contains("bv*[height<=1080]+ba/b[height<=1080]"))
            check("stdin is /dev/null (reads EOF)", read(stdinMark).hasPrefix("eof"))
            let r2 = run(exe, maxHeight: 480)
            check("maxHeight 480: cap in argv", read(args).contains("height<=480"))
            _ = r2
        }
        check("success: stderr noise with exit 0 is ignored", run(fake("echo 'WARNING: whatever' >&2\necho '\(goodJSON)'")).res?.videoUrl != nil)
        check("success: output split across writes", run(fake("printf '%s' '{\"title\":\"t\",\"url\":\"https://e.invalid/a\",'\nsleep 0.1\nprintf '%s' '\"vcodec\":\"v\",\"acodec\":\"a\",\"height\":360}'")).res?.videoUrl == "https://e.invalid/a")

        // ---- config tokens (no process started) ----
        do {
            let marker = "\(tmp)/ran-config.txt"
            let exe = fake("echo ran > '\(marker)'\necho '\(goodJSON)'")
            check("process_config: relative executable", run("yt-dlp").kind == "process_config")
            check("process_config: ./relative executable", run("./fake.sh").kind == "process_config")
            check("process_config: empty executable", run("").kind == "process_config")
            check("process_config: timeout 0", run(exe, timeout: 0).kind == "process_config")
            check("process_config: timeout negative", run(exe, timeout: -1).kind == "process_config")
            check("process_config: timeout NaN", run(exe, timeout: .nan).kind == "process_config")
            check("process_config: timeout infinite", run(exe, timeout: .infinity).kind == "process_config")
            check("process_config: timeout 301", run(exe, timeout: 301).kind == "process_config")
            check("process_config: nothing was spawned", !exists(marker))
            check("bad_url: ftp scheme", run(exe, url: "ftp://example.invalid/x").kind == "bad_url")
            check("bad_url: no scheme", run(exe, url: "example.invalid/x").kind == "bad_url")
            check("cap_invalid: maxHeight 0", run(exe, maxHeight: 0).kind == "cap_invalid")
            check("cap_invalid: maxHeight 1081", run(exe, maxHeight: 1081).kind == "cap_invalid")
            check("cap_invalid: maxHeight negative", run(exe, maxHeight: -5).kind == "cap_invalid")
            check("cookies_missing: absent file", run(exe, cookies: "\(tmp)/no-such-cookies.txt").kind == "cookies_missing")
            check("config refusals spawned nothing (still)", !exists(marker))
            // Cookies path is handed over as an argument and never read: use an empty temp file, no real cookies.
            let cf = "\(tmp)/empty-cookies.txt"; try! "".write(toFile: cf, atomically: true, encoding: .utf8)
            let args = "\(tmp)/args-cookies.txt"
            let exe2 = fake("printf '%s\\n' \"$@\" > '\(args)'\necho '\(goodJSON)'")
            check("cookies: existing file passes", run(exe2, cookies: cf).res?.videoUrl != nil)
            check("cookies: path passed after --cookies", { let a = read(args).split(separator: "\n").map(String.init); if let i = a.firstIndex(of: "--cookies") { return a[i + 1] == cf }; return false }())
        }

        // ---- spawn_failed ----
        check("spawn_failed: absolute path that does not exist", run("\(tmp)/does-not-exist").kind == "spawn_failed")
        do {
            let nx = "\(tmp)/not-executable.sh"; try! "#!/bin/sh\necho hi\n".write(toFile: nx, atomically: true, encoding: .utf8)
            chmod(nx, 0o644)
            check("spawn_failed: file without exec bit", run(nx).kind == "spawn_failed")
        }

        // ---- bad_json and format tokens ----
        check("bad_json: not JSON", run(fake("echo 'not json'")).kind == "bad_json")
        check("bad_json: empty stdout", run(fake("true")).kind == "bad_json")
        check("bad_json: JSON array, not object", run(fake("echo '[1,2]'")).kind == "bad_json")
        check("bad_json: truncated object", run(fake("printf '%s' '{\"url\":\"https://e.invalid/a\"'")).kind == "bad_json")
        check("no_formats: empty object", run(fake("echo '{}'")).kind == "no_formats")
        check("no_formats: empty formats list", run(fake("echo '{\"formats\":[]}'")).kind == "no_formats")
        check("no_format_within_cap: only a 2160p video", run(fake("echo '{\"formats\":[{\"url\":\"https://e.invalid/a\",\"vcodec\":\"v\",\"acodec\":\"a\",\"height\":2160}]}'")).kind == "no_format_within_cap")
        check("no_format_within_cap: cap flag set when a 4k exists beside a 720p", {
            let r = run(fake("echo '{\"formats\":[{\"url\":\"https://e.invalid/a\",\"vcodec\":\"v\",\"acodec\":\"a\",\"height\":2160},{\"url\":\"https://e.invalid/b\",\"vcodec\":\"v\",\"acodec\":\"a\",\"height\":720}]}'"))
            return r.res?.videoUrl == "https://e.invalid/b" && r.res?.capped == true }())
        check("split formats: video+audio URLs", {
            let r = run(fake("echo '{\"formats\":[{\"url\":\"https://e.invalid/v\",\"vcodec\":\"v\",\"acodec\":\"none\",\"height\":720},{\"url\":\"https://e.invalid/a\",\"vcodec\":\"none\",\"acodec\":\"a\",\"abr\":128}]}'"))
            return r.res?.videoUrl == "https://e.invalid/v" && r.res?.audioUrl == "https://e.invalid/a" }())

        // ---- stderr classification on non-zero exit ----
        let classCases: [(String, String)] = [
            ("auth_required", "ERROR: Sign in to confirm you are not a bot"),
            ("geo_blocked", "ERROR: This video is not available in your country"),
            ("unsupported_url", "ERROR: Unsupported URL: https://example.invalid/x"),
            ("network", "ERROR: Unable to download webpage: timed out"),
            ("unavailable", "ERROR: Video unavailable"),
            ("extractor_failed", "ERROR: something nobody planned for"),
        ]
        for (kind, msg) in classCases {
            check("exit 1 + stderr -> \(kind)", run(fake("echo '\(msg)' >&2\nexit 1")).kind == kind)
        }
        check("exit 1 with empty stderr -> extractor_failed", run(fake("exit 1")).kind == "extractor_failed")
        check("non-zero exit wins over valid stdout JSON", run(fake("echo '\(goodJSON)'\necho 'ERROR: Video unavailable' >&2\nexit 2")).kind == "unavailable")
        check("killed by signal (kill -9 self) -> extractor_failed", run(fake("kill -9 $$")).kind == "extractor_failed")
        check("error token does not carry stderr text", {
            do { _ = try YtdlpProcessSource.resolve(url: videoURL, executable: fake("echo 'ERROR: Video unavailable token=SECRETVALUE123' >&2\nexit 1"), timeout: 10); return false }
            catch { return !"\(error)".contains("SECRETVALUE123") && "\(error)" == "unavailable" }
        }())

        // ---- output limits ----
        check("stdout_limit: more than 8 MiB on stdout", run(fake("head -c 9437184 /dev/zero | tr '\\0' 'a'\n"), timeout: 20).kind == "stdout_limit")
        check("stderr_limit: more than 64 KiB on stderr", run(fake("head -c 100000 /dev/zero | tr '\\0' 'e' >&2\nexit 1"), timeout: 20).kind == "stderr_limit")
        check("big but under the cap: 1 MiB padding inside valid JSON", {
            let r = run(fake("printf '%s' '{\"title\":\"'\nhead -c 1048576 /dev/zero | tr '\\0' 'x'\nprintf '%s' '\",\"url\":\"https://e.invalid/a\",\"vcodec\":\"v\",\"acodec\":\"a\",\"height\":720}'"), timeout: 20)
            return r.res?.videoUrl == "https://e.invalid/a" }())

        // ---- timeout kills the whole process group ----
        do {
            let pidFile = "\(tmp)/child-pid-timeout.txt", leaderFile = "\(tmp)/leader-pid-timeout.txt"
            let exe = fake("echo $$ > '\(leaderFile)'\nsleep 30 &\necho $! > '\(pidFile)'\nsleep 30\n")
            let r = run(exe, timeout: 0.5)
            check("timeout: typed token", r.kind == "timeout")
            check("timeout: returns promptly (< 3 s)", r.secs < 3)
            let child = Int32(read(pidFile).trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
            let leader = Int32(read(leaderFile).trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
            check("timeout: pid files were written", child > 1 && leader > 1)
            check("timeout: background child sleep is gone", child > 1 && waitGone(child))
            check("timeout: group leader is gone", leader > 1 && waitGone(leader))
        }
        do {
            // Child and leader both ignore SIGTERM: only the SIGKILL escalation can end them.
            let pidFile = "\(tmp)/child-pid-term.txt"
            let exe = fake("trap '' TERM\n(trap '' TERM; sleep 30) &\necho $! > '\(pidFile)'\nwhile true; do sleep 1; done\n")
            let r = run(exe, timeout: 0.5)
            check("timeout, TERM ignored: typed token", r.kind == "timeout")
            check("timeout, TERM ignored: escalates to SIGKILL within 3 s", r.secs < 3)
            let child = Int32(read(pidFile).trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
            check("timeout, TERM ignored: child is gone", child > 1 && waitGone(child))
        }
        do {
            // Output already printed before the timeout is not returned as a success.
            let r = run(fake("echo '\(goodJSON)'\nsleep 30"), timeout: 0.5)
            check("timeout after printing valid JSON still fails as timeout", r.kind == "timeout")
        }

        // ---- cancellation ----
        do {
            let marker = "\(tmp)/ran-cancel-before.txt"
            let c = YtdlpProcessCancellation(); c.cancel()
            let r = run(fake("echo ran > '\(marker)'\necho '\(goodJSON)'"), cancel: c)
            check("cancel before start: typed token", r.kind == "cancelled")
            check("cancel before start: nothing spawned", !exists(marker))
            check("cancel before start: immediate (< 1 s)", r.secs < 1)
        }
        do {
            let pidFile = "\(tmp)/child-pid-cancel.txt"
            let exe = fake("sleep 30 &\necho $! > '\(pidFile)'\nsleep 30\n")
            let c = YtdlpProcessCancellation()
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.4) { c.cancel() }
            let r = run(exe, timeout: 20, cancel: c)
            check("cancel during run: typed token", r.kind == "cancelled")
            check("cancel during run: returns long before the timeout (< 5 s)", r.secs < 5)
            let child = Int32(read(pidFile).trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
            check("cancel during run: background child is gone", child > 1 && waitGone(child))
        }
        do {
            // Cancellation token is reusable state: a cancelled token stays cancelled for the next call.
            let c = YtdlpProcessCancellation(); c.cancel()
            let exe = fake("echo '\(goodJSON)'")
            check("cancelled token stays cancelled on a second call", run(exe, cancel: c).kind == "cancelled" && run(exe, cancel: c).kind == "cancelled")
            check("fresh token after a cancelled one succeeds", run(exe).res != nil)
        }
        check("cancel after completion changes nothing", {
            let c = YtdlpProcessCancellation()
            let r = run(fake("echo '\(goodJSON)'"), cancel: c); c.cancel()
            return r.res?.videoUrl != nil }())

        // ---- no leftover children: repeat runs do not leak the fake ----
        do {
            var allGone = true
            for i in 0..<3 {
                let pf = "\(tmp)/loop-\(i).txt"
                _ = run(fake("sleep 30 &\necho $! > '\(pf)'\nsleep 30"), timeout: 0.3)
                let child = Int32(read(pf).trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
                if !(child > 1 && waitGone(child)) { allGone = false }
            }
            check("3 repeated timeouts leave no child behind", allGone)
        }

        fflush(nil)
        #else
        print("NOT_RUN: Linux only (process code is #if os(Linux))")
        #endif
    }
}
