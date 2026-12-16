import Foundation
import GorAVSubtitles

// 1ns-303 (a sidecar directory that could not be read is not a video without sidecars).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum SessionRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let fm = FileManager.default

    static func makeDir() -> String {
        let dir = NSTemporaryDirectory() + "1ns303-" + UUID().uuidString
        try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    static func touch(_ dir: String, _ name: String) {
        fm.createFile(atPath: dir + "/" + name, contents: Data("1\n00:00:01,000 --> 00:00:02,000\nhi\n".utf8))
    }

    static func trackLoader() -> SubtitleSidecarSession.Loader {
        { path in
            SubtitleTrack.Track(format: "srt",
                                cues: [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["hi"])],
                                styles: [], unsupportedOverrides: [], skippedStyles: [],
                                playResX: nil, playResY: nil)
        }
    }

    @MainActor
    static func run() async {
        // W1 a directory the process cannot list is not a video without sidecars: discovery names the
        // refusal and the session answers .unreadable. No fallback arm - a runner that can still list a
        // 0o111 directory (root) fails here, and that is the honest result.
        let d1 = makeDir()
        touch(d1, "movie.mp4")
        try? fm.setAttributes([.posixPermissions: 0o111], ofItemAtPath: d1)
        let s1 = SubtitleSidecarSession(session: 1, emit: { _ in }, loader: trackLoader())
        let accepted = s1.replaceSource(path: d1 + "/movie.mp4")
        let firstAnswer = await s1.loadExactPrimary()
        var w1 = false
        if let src = s1.sourcePath {
            let dir = (src as NSString).deletingLastPathComponent
            w1 = s1.discovery.refusal == .directoryUnreadable(dir) && firstAnswer == .refused(.unreadable)
        }
        check(w1, "W1 an unlistable directory answers .unreadable, not .noExactSidecar")
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: d1)

        // W2 the video itself is still accepted: only the sidecar directory could not be read
        check(accepted == nil, "W2 the video is still accepted when the folder cannot be read")

        // W3 the session carries the refusal itself, and it names the directory it could not read
        var w3 = false
        if case .refused(.directoryUnreadable(let named)) = s1.discovery,
           let src = s1.sourcePath, named == (src as NSString).deletingLastPathComponent {
            w3 = true
        }
        check(w3, "W3 the session's discovery answer names the directory it could not read")

        // W4 candidates stay empty when discovery is refused
        check(s1.candidates.isEmpty, "W4 candidates stay empty when discovery is refused")

        // W5 a readable directory with no sidecars is still the fact "no exact sidecar"
        let d5 = makeDir()
        touch(d5, "movie.mp4")
        let s5 = SubtitleSidecarSession(session: 5, emit: { _ in }, loader: trackLoader())
        let _ = s5.replaceSource(path: d5 + "/movie.mp4")
        check(await s5.loadExactPrimary() == .noExactSidecar,
              "W5 a readable directory with no sidecars stays .noExactSidecar")

        // W6 a readable directory with an exact srt still selects it
        let d6 = makeDir()
        touch(d6, "movie.mp4"); touch(d6, "movie.srt")
        let s6 = SubtitleSidecarSession(session: 6, emit: { _ in }, loader: trackLoader())
        let _ = s6.replaceSource(path: d6 + "/movie.mp4")
        var w6 = false
        if case .selected(let path, .primary) = await s6.loadExactPrimary() {
            w6 = path.hasSuffix("/movie.srt")
        }
        check(w6, "W6 a readable directory with an exact srt still selects it")

        // W7 a new source resets the discovery answer: a good source after a bad one is not refused
        let _ = s1.replaceSource(path: d6 + "/movie.mp4")
        let afterReset = await s1.loadExactPrimary()
        check(s1.discovery.refusal == nil && afterReset != .refused(.unreadable),
              "W7 a new source resets the discovery answer")

        // W8 skipped entries ride on the session's discovery answer
        let d8 = makeDir()
        touch(d8, "movie.mp4")
        try? fm.createDirectory(atPath: d8 + "/movie.srt", withIntermediateDirectories: true)
        let s8 = SubtitleSidecarSession(session: 8, emit: { _ in }, loader: trackLoader())
        let _ = s8.replaceSource(path: d8 + "/movie.mp4")
        check(s8.discovery.skipped.first?.reason == .notARegularFile,
              "W8 skipped entries ride on the session's discovery answer")

        // W9 an explicit path in an unlistable directory answers .unreadable, never .notDiscovered
        let d9 = makeDir()
        touch(d9, "movie.mp4")
        try? fm.setAttributes([.posixPermissions: 0o111], ofItemAtPath: d9)
        let s9 = SubtitleSidecarSession(session: 9, emit: { _ in }, loader: trackLoader())
        let _ = s9.replaceSource(path: d9 + "/movie.mp4")
        let pick = await s9.select(path: d9 + "/movie.en.srt", slot: .primary)
        var w9 = false
        if let src = s9.sourcePath {
            let dir = (src as NSString).deletingLastPathComponent
            w9 = s9.discovery.refusal == .directoryUnreadable(dir) && pick == .refused(.unreadable)
        }
        check(w9, "W9 an explicit path in an unlistable directory answers .unreadable")
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: d9)

        // W10 a non-absolute path is still .unsupportedSource
        let s10 = SubtitleSidecarSession(session: 10, emit: { _ in }, loader: trackLoader())
        check(s10.replaceSource(path: "movie.mp4") == .unsupportedSource,
              "W10 a non-absolute path is still .unsupportedSource")

        // W11 a directory as the source is still .sourceUnavailable
        let d11 = makeDir()
        let s11 = SubtitleSidecarSession(session: 11, emit: { _ in }, loader: trackLoader())
        check(s11.replaceSource(path: d11) == .sourceUnavailable,
              "W11 a directory as the source is still .sourceUnavailable")

        // W12 an exact ass candidate is still .unsupportedASS, and a closed session still .closed
        let d12 = makeDir()
        touch(d12, "movie.mp4"); touch(d12, "movie.ass")
        let s12 = SubtitleSidecarSession(session: 12, emit: { _ in }, loader: trackLoader())
        let _ = s12.replaceSource(path: d12 + "/movie.mp4")
        let assAnswer = await s12.loadExactPrimary() == .refused(.unsupportedASS)
        s12.close()
        let closedAnswer = await s12.loadExactPrimary() == .refused(.closed)
        check(assAnswer && closedAnswer, "W12 an exact ass is .unsupportedASS and a closed session is .closed")
    }

    static func finish() {
        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main {
    static func main() async {
        await SessionRunner.run()
        SessionRunner.finish()
    }
}
