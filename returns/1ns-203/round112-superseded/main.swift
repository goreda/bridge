import Foundation
import GorAVSubtitles

// 1ns-203 host: CONF-global-sub-file-paths in SubtitleAutoLoad. Pure (no I/O):
// pins resolveSearchOrder over synthetic folder listings and the default
// folder order constant. Convention: PASS:/FAIL:, ALL_CHECKS_PASS or
// FAILURES=<n>, exit 0/1 (subtitle-tests convention).

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

func paths(_ list: [SubtitleAutoLoad.Candidate]) -> [String] { list.map { $0.path } }

// The default folder list is the row's six names, in order.
check(SubtitleAutoLoad.subFilePathsDefault == ["sub", "Sub", "subs", "Subs", "subtitles", "Subtitles"],
      "default folders are sub;Sub;subs;Subs;subtitles;Subtitles in order")

let listings: [(folder: String, entries: [String])] = [
    ("", ["movie.en.srt", "notes.txt", "movie.srt"]),
    ("sub", ["movie.srt", "movie.fr.srt", "movie.de.srt"]),
    ("subs", ["movie.de.srt", "movie.tr.srt"]),
    ("subtitles", ["other.srt", "movie.ass"]),
]

let found = SubtitleAutoLoad.resolveSearchOrder(filmDir: "/f", baseName: "movie", listings: listings)

// First hit per name wins: movie.srt from the film's folder shadows sub/movie.srt;
// movie.de.srt from sub shadows subs/movie.de.srt.
check(paths(found) == ["/f/movie.srt", "/f/movie.en.srt", "/f/sub/movie.de.srt", "/f/sub/movie.fr.srt", "/f/subs/movie.tr.srt", "/f/subtitles/movie.ass"],
      "first hit per name wins, folder order respected, within a folder exact then tagged by path")

// Non-matching entries are skipped: wrong extension and a different basename.
check(!paths(found).contains("/f/notes.txt") && !paths(found).contains("/f/subtitles/other.srt"),
      "non-subtitle and other-basename entries skipped")

// No path outside the film's folder is ever constructed.
check(found.allSatisfy { $0.path.hasPrefix("/f/") }, "every candidate path stays under the film's folder")

// Shadowing is by the exact file-name string; the basename match itself is
// case-sensitive (today's rule), while the extension match is case-insensitive.
let cased = SubtitleAutoLoad.resolveSearchOrder(filmDir: "/f", baseName: "movie",
    listings: [("", ["movie.srt"]), ("Sub", ["MOVIE.srt"]), ("subs", ["movie.SRT"])])
check(paths(cased) == ["/f/movie.srt", "/f/subs/movie.SRT"],
      "basename match is case-sensitive (MOVIE.srt skipped), extension is not (movie.SRT kept), case-differing names are not shadowed")

// A film in the working directory (empty filmDir) yields plain relative paths.
let rel = SubtitleAutoLoad.resolveSearchOrder(filmDir: "", baseName: "movie",
    listings: [("", ["movie.srt"]), ("sub", ["movie.en.srt"])])
check(paths(rel) == ["movie.srt", "sub/movie.en.srt"], "empty filmDir gives relative paths without a leading separator")

// Empty listings find nothing, and an empty result is a fact, not an error.
check(SubtitleAutoLoad.resolveSearchOrder(filmDir: "/f", baseName: "movie", listings: []).isEmpty, "empty listings -> empty result")

// Format normalization survives the search: .ssa reports ass.
let ssa = SubtitleAutoLoad.resolveSearchOrder(filmDir: "/f", baseName: "movie", listings: [("sub", ["movie.ssa"])])
check(ssa.count == 1 && ssa[0].format == "ass" && ssa[0].tag == nil, "ssa normalizes to ass in subfolders too")

if failures == 0 { print("ALL_CHECKS_PASS") } else { print("FAILURES=\(failures)") }
exit(failures == 0 ? 0 : 1)
