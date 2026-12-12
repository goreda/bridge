import Foundation
import GorAVSubtitles

// 1ns-302 (discovery that could not list the directory says so, instead of reporting no sidecars).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum AutoloadRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let fm = FileManager.default

    static func makeDir() -> String {
        let dir = NSTemporaryDirectory() + "1ns302-" + UUID().uuidString
        try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    static func touch(_ dir: String, _ name: String) {
        fm.createFile(atPath: dir + "/" + name, contents: Data("x".utf8))
    }

    static func main() {
        // A1 an exact-basename sidecar is found and carries no tag
        let d1 = makeDir()
        touch(d1, "movie.mp4"); touch(d1, "movie.srt")
        let o1 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d1 + "/movie.mp4")
        check(o1.candidates.count == 1 && o1.candidates.first?.tag == nil
              && o1.candidates.first?.format == "srt" && o1.skipped.isEmpty,
              "A1 an exact-basename sidecar is found with no tag")

        // A2 exact matches come first, then tagged matches sorted by path
        let d2 = makeDir()
        touch(d2, "movie.mp4"); touch(d2, "movie.srt"); touch(d2, "movie.en.srt"); touch(d2, "movie.de.vtt")
        let o2 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d2 + "/movie.mp4")
        let paths2 = o2.candidates.map { ($0.path as NSString).lastPathComponent }
        check(paths2 == ["movie.srt", "movie.de.vtt", "movie.en.srt"],
              "A2 exact first, then tagged sorted by path")

        // A3 a directory with no sidecars is a listed, empty answer - the fact "none here"
        let d3 = makeDir()
        touch(d3, "movie.mp4")
        let o3 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d3 + "/movie.mp4")
        check(o3.candidates.isEmpty && o3.skipped.isEmpty && o3.refusal == nil,
              "A3 a directory with no sidecars is a listed empty answer")

        // A4 an unlistable directory is a refusal that names the directory, not an empty answer
        let missing = NSTemporaryDirectory() + "1ns302-missing-" + UUID().uuidString
        let o4 = SubtitleAutoLoad.discoverOutcome(forVideoPath: missing + "/movie.mp4")
        check(o4.refusal == .directoryUnreadable(missing) && o4.candidates.isEmpty,
              "A4 an unlistable directory is refused and names the directory")

        // A5 a video path with no usable basename is its own refusal
        check(SubtitleAutoLoad.discoverOutcome(forVideoPath: "").refusal == .noUsableBasename,
              "A5 a video path with no usable basename is refused by name")

        // A6 a directory named like a sidecar is skipped as not a regular file
        let d6 = makeDir()
        touch(d6, "movie.mp4")
        try? fm.createDirectory(atPath: d6 + "/movie.srt", withIntermediateDirectories: true)
        let o6 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d6 + "/movie.mp4")
        check(o6.candidates.isEmpty && o6.skipped.count == 1 && o6.skipped.first?.reason == .notARegularFile,
              "A6 a directory named like a sidecar is skipped as not a regular file")

        // A7 a broken symbolic link is skipped as unresolved
        let d7 = makeDir()
        touch(d7, "movie.mp4")
        try? fm.createSymbolicLink(atPath: d7 + "/movie.en.srt", withDestinationPath: d7 + "/nowhere.srt")
        let o7 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d7 + "/movie.mp4")
        check(o7.candidates.isEmpty && o7.skipped.first?.reason == .symlinkUnresolved,
              "A7 a broken symbolic link is skipped as unresolved")

        // A8 a symbolic link to a real file is still a candidate, identified by the discovered path
        let d8 = makeDir()
        touch(d8, "movie.mp4"); touch(d8, "real.en.srt")
        try? fm.createSymbolicLink(atPath: d8 + "/movie.en.srt", withDestinationPath: d8 + "/real.en.srt")
        let o8 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d8 + "/movie.mp4")
        check(o8.candidates.count == 1 && o8.candidates.first?.path == d8 + "/movie.en.srt"
              && o8.candidates.first?.tag == "en",
              "A8 a symbolic link to a real file is a candidate at its discovered path")

        // A9 an empty tag is skipped with its own reason
        let d9 = makeDir()
        touch(d9, "movie.mp4"); touch(d9, "movie..srt")
        let o9 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d9 + "/movie.mp4")
        check(o9.candidates.isEmpty && o9.skipped.first?.reason == .emptyTag,
              "A9 an empty tag is skipped with its own reason")

        // A10 an unknown extension is neither a candidate nor a skip
        let d10 = makeDir()
        touch(d10, "movie.mp4"); touch(d10, "movie.txt")
        let o10 = SubtitleAutoLoad.discoverOutcome(forVideoPath: d10 + "/movie.mp4")
        check(o10.candidates.isEmpty && o10.skipped.isEmpty,
              "A10 an unknown extension is neither a candidate nor a skip")

        // A11 discover answers exactly the outcome's candidates, for every input above
        var same = true
        for path in [d1 + "/movie.mp4", d2 + "/movie.mp4", d3 + "/movie.mp4", missing + "/movie.mp4",
                     "", d6 + "/movie.mp4", d7 + "/movie.mp4", d8 + "/movie.mp4",
                     d9 + "/movie.mp4", d10 + "/movie.mp4"] {
            if SubtitleAutoLoad.discover(forVideoPath: path)
                != SubtitleAutoLoad.discoverOutcome(forVideoPath: path).candidates { same = false }
        }
        check(same, "A11 discover answers exactly the outcome's candidates")

        // A12 a skipped entry carries the discovered path, never a resolved link target
        check(o7.skipped.first?.path == d7 + "/movie.en.srt",
              "A12 a skipped entry carries the discovered path")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { AutoloadRunner.main() } }
