import Foundation
import GorAVSubtitles

enum B11Runner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let videoPath = "/media/films/movie.mkv"
        let videoDir = "/media/films"

        // S1 no configured search paths: the video's own directory, nothing else
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: []) == .success([videoDir]), "S1 empty list is the video directory only")

        // S2 the configured order is the returned order
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["sub", "Subs"]) == .success([videoDir, videoDir + "/sub", videoDir + "/Subs"]), "S2 configured order preserved")

        // S3 a repeated entry collapses to its first occurrence
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["sub", "sub"]) == .success([videoDir, videoDir + "/sub"]), "S3 duplicate entry collapses")

        // S4 an absolute entry is a typed refusal, never a silent skip
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["/abs"]) == .failure(.notADirectoryName("/abs")), "S4 absolute entry refused by name")

        // S5 a parent traversal is refused
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["../x"]) == .failure(.notADirectoryName("../x")), "S5 traversal refused")

        // S6 a separator makes the entry a path, not a directory name
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: ["a/b"]) == .failure(.notADirectoryName("a/b")), "S6 separator refused")

        // S7 an empty entry is refused
        check(SubtitleAutoLoad.searchDirectories(forVideoPath: videoPath, searchPaths: [""]) == .failure(.notADirectoryName("")), "S7 empty entry refused")

        // S8 candidates follow directory order, and exact-basename before tagged inside one directory
        let listings = [videoDir: ["movie.srt", "movie.en.srt"], videoDir + "/sub": ["movie.srt"]]
        check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["sub"], entriesByDirectory: listings).map { $0.map(\.path) } == .success([videoDir + "/movie.srt", videoDir + "/movie.en.srt", videoDir + "/sub/movie.srt"]), "S8 directory order then exact before tagged")

        // S9 a configured directory with no listing contributes nothing and is not an error
        check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["absent"], entriesByDirectory: [videoDir: ["movie.srt"]]).map { $0.map(\.path) } == .success([videoDir + "/movie.srt"]), "S9 absent directory is not an error")

        // S10 no sidecar anywhere is an empty result, never a refusal
        check(SubtitleAutoLoad.discover(forVideoPath: videoPath, searchPaths: ["sub"], entriesByDirectory: [videoDir: ["movie.mkv", "notes.txt"]]).map { $0.count } == .success(0), "S10 no sidecars is a fact, not an error")
        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { B11Runner.main() }
}
