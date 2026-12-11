// 1ns-240 (PROP-audio) counting runner, in the shape the card requires
// (packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift): import,
// a counting check, the assertions unchanged, a printed count, and exit
// codes that mean something. The 7 assertions and their comments below are
// the fragment files/AUDIO-tests.swift byte for byte at their original
// indentation; only the fragment's header paragraph is replaced by this
// one, and the module import is GorAVPlaybackCore, the card's module.
// ALL_CHECKS_PASS n=7 on success, FAILURES=n on failure, and a zero-check
// run prints ALL_CHECKS_PASS n=0 and exits 1.

import Foundation
import GorAVPlaybackCore

enum AudioRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
let only = AudioTrackInfo(index: 1, language: "en", title: "English", isDefault: true)!
let second = AudioTrackInfo(index: 2, language: "tr", title: "Turkish", isDefault: false)!
let tracks = [only, second]

// S1 auto over one track selects it and reports the selector it came from
check(AudioTrackPlan.current(from: [only], selected: .auto).map { $0.track.index == 1 && $0.selector == .auto } == .success(true), "S1 auto reports the track and the selector")

// S2 auto over no tracks refuses by name, never an empty pick
check(AudioTrackPlan.current(from: [], selected: .auto) == .failure(.noAudioTracks), "S2 empty inventory refuses with noAudioTracks")

// S3 an index pick reports that same track
check(AudioTrackPlan.current(from: tracks, selected: .index(2)).map { $0.track.index == 2 } == .success(true), "S3 index pick reports its track")

// S4 an absent index refuses with the index carried
check(AudioTrackPlan.current(from: tracks, selected: .index(7)) == .failure(.requestedIndexAbsent(7)), "S4 absent index refused by name")

// S5 a language pick is case-insensitive and reports the requested language
check(AudioTrackPlan.current(from: tracks, selected: .language("TR")).map { $0.track.index == 2 && $0.selector == .language("TR") } == .success(true), "S5 language pick is case-insensitive")

// S6 an absent language refuses with the language carried
check(AudioTrackPlan.current(from: tracks, selected: .language("de")) == .failure(.requestedLanguageAbsent("de")), "S6 absent language refused by name")

// S7 a duplicated index in the inventory is refused before any pick
let dup = [AudioTrackInfo(index: 1, language: "en", title: nil, isDefault: true)!, AudioTrackInfo(index: 1, language: "tr", title: nil, isDefault: false)!]
check(AudioTrackPlan.current(from: dup, selected: .auto) == .failure(.duplicateIndex(1)), "S7 duplicate index refused before the pick")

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
    static func main() { AudioRunner.main() }
}
