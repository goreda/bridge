import Foundation
import GorAVSubtitles

enum B12Runner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let videoPath = "/media/films/movie.mkv"
        let videoDir = "/media/films"
        let listings = [videoDir: ["movie.srt", "movie.en.srt", "other.srt", "notes.txt"]]

        // S1-S4 the four mpv values parse to their own cases
        check(SubtitleAutoLoadMode(configured: "no") == .no, "S1 no")
        check(SubtitleAutoLoadMode(configured: "exact") == .exact, "S2 exact")
        check(SubtitleAutoLoadMode(configured: "fuzzy") == .fuzzy, "S3 fuzzy")
        check(SubtitleAutoLoadMode(configured: "all") == .all, "S4 all")

        // S5 an unknown value is refused by name, never defaulted
        check(SubtitleAutoLoad.parseMode("bogus") == .failure(.unknownMode("bogus")), "S5 unknown mode refused by name")

        // S6 an empty value is refused
        check(SubtitleAutoLoad.parseMode("") == .failure(.unknownMode("")), "S6 empty mode refused")

        // S7 the value is case-significant: "All" is not "all"
        check(SubtitleAutoLoad.parseMode("All") == .failure(.unknownMode("All")), "S7 case is significant")

        // S8 .no discovers nothing even where candidates exist
        check(SubtitleAutoLoad.candidates(mode: .no, forVideoPath: videoPath, searchPaths: [], entriesByDirectory: listings).map { $0.count } == .success(0), "S8 no mode discovers nothing")

        // S9 .exact keeps only the exact-basename match
        check(SubtitleAutoLoad.candidates(mode: .exact, forVideoPath: videoPath, searchPaths: [], entriesByDirectory: listings).map { $0.map(\.path) } == .success([videoDir + "/movie.srt"]), "S9 exact keeps the exact match only")

        // S10 .fuzzy is today's behaviour: exact first, then tagged
        check(SubtitleAutoLoad.candidates(mode: .fuzzy, forVideoPath: videoPath, searchPaths: [], entriesByDirectory: listings).map { $0.map(\.path) } == .success([videoDir + "/movie.srt", videoDir + "/movie.en.srt"]), "S10 fuzzy keeps exact then tagged")

        // S11 .all also carries a file whose basename does not match, with no tag
        check(SubtitleAutoLoad.candidates(mode: .all, forVideoPath: videoPath, searchPaths: [], entriesByDirectory: listings).map { $0.contains(where: { $0.path == videoDir + "/other.srt" && $0.tag == nil }) } == .success(true), "S11 all carries an unrelated basename with no tag")

        // S12 .all still refuses an extension discovery never returns
        check(SubtitleAutoLoad.candidates(mode: .all, forVideoPath: videoPath, searchPaths: [], entriesByDirectory: listings).map { $0.contains(where: { $0.path.hasSuffix(".txt") }) } == .success(false), "S12 all still excludes unknown extensions")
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
    static func main() { B12Runner.main() }
}
