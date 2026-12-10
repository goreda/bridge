import Foundation
import GorAVSubtitles

// 1ns-205 host: CONF-global-subs-with-matching-audio in SubtitleTrack.
// Pure (no I/O). Convention: PASS:/FAIL:, ALL_CHECKS_PASS or FAILURES=<n>,
// exit 0/1 (subtitle-tests convention).

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

typealias Hint = SubtitleTrack.LanguageHint
let slang = ["English", "english", "en", "eng", "enm", "ar", "ara"]
let tracks = [Hint(code: "en", name: nil), Hint(code: "tr", name: nil), Hint(code: "ara", name: nil)]

// With yes, a track matching the audio language wins over the slang order:
// en is the slang winner, but the audio is Turkish.
check(SubtitleTrack.preferredTrackIndex(hints: tracks, audioLanguage: "tr", subsWithMatchingAudio: true, slang: slang) == 1,
      "audio language match beats the slang order")

// The audio match is case-insensitive on code and name.
check(SubtitleTrack.preferredTrackIndex(hints: tracks, audioLanguage: "TR", subsWithMatchingAudio: true, slang: slang) == 1,
      "audio match is case-insensitive")
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: nil, name: "Turkish"), Hint(code: "en", name: nil)], audioLanguage: "Turkish", subsWithMatchingAudio: true, slang: slang) == 0,
      "audio match on the track name")

// With no audio-language match, the slang order decides.
check(SubtitleTrack.preferredTrackIndex(hints: tracks, audioLanguage: "de", subsWithMatchingAudio: true, slang: slang) == 0,
      "no audio match falls back to the slang order")
check(SubtitleTrack.preferredTrackIndex(hints: tracks, audioLanguage: nil, subsWithMatchingAudio: true, slang: slang) == 0,
      "nil audio language falls back to the slang order")

// With the key at no, the slang order decides even when a track matches the audio.
check(SubtitleTrack.preferredTrackIndex(hints: tracks, audioLanguage: "tr", subsWithMatchingAudio: false, slang: slang) == 0,
      "key at no ignores the audio language")

// Several tracks matching the audio language: the earliest wins.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "tr", name: nil), Hint(code: "tur", name: nil)], audioLanguage: "tr", subsWithMatchingAudio: true, slang: slang) == 0,
      "tie among audio matches keeps the earlier track")

// Fallback preserves the full slang semantics: tie keeps the earlier track.
check(SubtitleTrack.preferredTrackIndex(hints: [Hint(code: "en", name: nil), Hint(code: "eng", name: nil)], audioLanguage: "de", subsWithMatchingAudio: true, slang: slang) == 0,
      "slang fallback still keeps the earlier track on a tie")

if failures == 0 { print("ALL_CHECKS_PASS") } else { print("FAILURES=\(failures)") }
exit(failures == 0 ? 0 : 1)
