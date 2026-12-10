import Foundation
import GorAVSubtitles

// 1ns-204 host: CONF-global-slang in SubtitleTrack. Pure (no I/O).
// Convention: PASS:/FAIL:, ALL_CHECKS_PASS or FAILURES=<n>, exit 0/1
// (subtitle-tests convention).

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

typealias Hint = SubtitleTrack.LanguageHint
let slang = ["English", "english", "en", "eng", "enm", "ar", "ara"]

// The default list is the row's list, in order.
check(SubtitleTrack.slangDefault == slang, "slangDefault is English,english,en,eng,enm,ar,ara in order")

// The first slang entry that any track matches wins, even when a later track
// matches an earlier track's entry... order is by the slang list, not by track order.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "ara", name: nil), Hint(code: "en", name: nil)], slang: slang) == 1,
      "en (slang index 2) beats ara (slang index 6) although the ara track comes first")

// Matching is case-insensitive on the ISO code.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "EN", name: nil)], slang: slang) == 0, "code match is case-insensitive")

// Matching is case-insensitive on the track's name.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: nil, name: "ENGLISH")], slang: slang) == 0, "name match is case-insensitive")
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "fr", name: "English track")], slang: slang) == nil, "name must EQUAL the entry, not contain it")

// A tie keeps the earlier track: two tracks match the same entry.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "en", name: nil), Hint(code: "eng", name: nil)], slang: slang) == 0,
      "tie keeps the earlier track")
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "fr", name: nil), Hint(code: "en", name: nil), Hint(code: "en", name: nil)], slang: slang) == 1,
      "tie keeps the earlier of the matching pair, skipping non-matches")

// english the word and en the code are different entries: English (index 0)
// matches a name, english (index 1) matches it too; the FIRST entry wins.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "en", name: "English")], slang: slang) == 0, "one track can match several entries; the earliest entry decides")

// No match -> nil; empty list -> nil.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "fr", name: nil)], slang: slang) == nil, "no match returns nil")
check(SubtitleTrack.preferredTrackIndex(hints: [], slang: slang) == nil, "empty track list returns nil")
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: nil, name: nil)], slang: slang) == nil, "a hint with neither code nor name never matches")

if failures == 0 { print("ALL_CHECKS_PASS") } else { print("FAILURES=\(failures)") }
exit(failures == 0 ? 0 : 1)
