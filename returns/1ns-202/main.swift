import Foundation
import GorAVSubtitles

// 1ns-202 host: CONF-global-sub-auto=all in SubtitleAutoLoad. Pure (no I/O):
// pins orderedForSubAutoAll and the sub-auto discovery composition over
// synthetic candidate lists. Convention: PASS:/FAIL:, ALL_CHECKS_PASS or
// FAILURES=<n>, exit 0/1 (subtitle-tests convention). Build: compile
// GorAVSubtitles with swiftc -emit-module -emit-library -module-name
// GorAVSubtitles, then this file with -I/-L (see README).

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

typealias Candidate = SubtitleAutoLoad.Candidate
func c(_ path: String, _ tag: String?) -> Candidate { Candidate(path: path, tag: tag, format: "srt") }
func paths(_ list: [Candidate]) -> [String] { list.map { $0.path } }

let slang = ["English", "english", "en", "eng", "enm", "ar", "ara"]

// Every sidecar is kept, ordered by language preference then file name.
let pool = [
    c("/f/movie.srt", nil),
    c("/f/movie.ara.srt", "ara"),
    c("/f/movie.fr.srt", "fr"),
    c("/f/movie.en.srt", "en"),
    c("/f/movie.English.srt", "English"),
]
let ordered = SubtitleAutoLoad.orderedForSubAutoAll(pool, languagePreference: slang)
check(ordered.count == pool.count, "all sidecars kept, not only the first match")
check(paths(ordered) == ["/f/movie.English.srt", "/f/movie.en.srt", "/f/movie.ara.srt", "/f/movie.fr.srt", "/f/movie.srt"],
      "preference order English/en(=english) then ara, unmatched after, untagged last")

// Preference rank: the FIRST matching slang entry wins; case-insensitive on the tag.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll([c("/f/movie.EN.srt", "EN"), c("/f/movie.english.srt", "english")], languagePreference: slang))
      == ["/f/movie.english.srt", "/f/movie.EN.srt"],
      "english (index 1) beats en (index 2); case-insensitive tag match")

// Two tags matching the SAME entry tie-break by file name.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll([c("/f/movie.z.en.srt", "EN"), c("/f/movie.a.en.srt", "en")], languagePreference: slang))
      == ["/f/movie.a.en.srt", "/f/movie.z.en.srt"], "same preference rank ties by file name")

// Unmatched tags sort after every matched tag, by file name among themselves.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll([c("/f/movie.zz.srt", "zz"), c("/f/movie.aa.srt", "aa"), c("/f/movie.ara.srt", "ara")], languagePreference: slang))
      == ["/f/movie.ara.srt", "/f/movie.aa.srt", "/f/movie.zz.srt"], "unmatched tags after matched, by file name")

// Exact-basename candidates carry no tag: unmatched when a preference list is given.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll([c("/f/movie.srt", nil), c("/f/movie.ara.srt", "ara")], languagePreference: slang))
      == ["/f/movie.ara.srt", "/f/movie.srt"], "untagged exact match ranks after matched tags")

// Empty preference list: pure file-name order.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll([c("/f/movie.srt", nil), c("/f/movie.en.srt", "en")], languagePreference: []))
      == ["/f/movie.en.srt", "/f/movie.srt"], "empty preference is pure file-name order")

// The sort is stable and deterministic: sorting an already sorted list changes nothing.
check(paths(SubtitleAutoLoad.orderedForSubAutoAll(ordered, languagePreference: slang)) == paths(ordered), "ordering is idempotent")

if failures == 0 { print("ALL_CHECKS_PASS") } else { print("FAILURES=\(failures)") }
exit(failures == 0 ? 0 : 1)
