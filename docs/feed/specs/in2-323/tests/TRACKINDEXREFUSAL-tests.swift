import Foundation
import GorAVPlaybackCore

// Acceptance for in2-316: an audio track record that cannot be built names why, instead of
// answering nil for a negative container stream index and saying nothing about it.
// Base arm: this file does not compile against the base AudioTrackPlan.swift, because
// AudioTrackInfo.checked and AudioTrackInfoRefusal do not exist there - the red arm is by
// construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

// 1. a good record is built exactly as before, fields and all.
if case .success(let track) = AudioTrackInfo.checked(index: 3, language: "tur", title: "Main", isDefault: true) {
    check("a non-negative index builds", track.index == 3, "got \(track.index)")
    check("the language survives", track.language == "tur", "got \(String(describing: track.language))")
    check("the title survives", track.title == "Main", "got \(String(describing: track.title))")
    check("the default flag survives", track.isDefault == true)
} else {
    check("a non-negative index builds", false, "refused")
}

// 2. index 0 is a real container stream index, not a refusal.
if case .success(let zero) = AudioTrackInfo.checked(index: 0, language: nil, title: nil, isDefault: false) {
    check("index 0 builds", zero.index == 0)
} else {
    check("index 0 builds", false, "refused")
}

// 3. a negative index is refused by name, carrying the value the caller passed.
check("a negative index is named .negativeIndex",
      AudioTrackInfo.checked(index: -1, language: nil, title: nil, isDefault: false) == .failure(.negativeIndex(-1)),
      "got \(String(describing: AudioTrackInfo.checked(index: -1, language: nil, title: nil, isDefault: false)))")
check("the refusal carries the value it saw, not a constant",
      AudioTrackInfo.checked(index: -5, language: nil, title: nil, isDefault: false) == .failure(.negativeIndex(-5)),
      "got \(String(describing: AudioTrackInfo.checked(index: -5, language: nil, title: nil, isDefault: false)))")
check("the refusal reads as a sentence",
      AudioTrackInfoRefusal.negativeIndex(-5).description == "negative stream index -5",
      "got \(AudioTrackInfoRefusal.negativeIndex(-5).description)")

// 4. the shipped failable init answers exactly as before, and agrees with checked().
check("the failable init refuses a negative index", AudioTrackInfo(index: -1, language: nil, title: nil, isDefault: false) == nil)
if let built = AudioTrackInfo(index: 7, language: "eng", title: "Commentary", isDefault: false),
   case .success(let checkedTrack) = AudioTrackInfo.checked(index: 7, language: "eng", title: "Commentary", isDefault: false) {
    check("the failable init and checked() build the same record", built == checkedTrack)
} else {
    check("the failable init and checked() build the same record", false, "one side refused")
}
check("the failable init agrees with checked() on a refusal",
      (AudioTrackInfo(index: -2, language: nil, title: nil, isDefault: false) == nil)
        == (AudioTrackInfo.checked(index: -2, language: nil, title: nil, isDefault: false) == .failure(.negativeIndex(-2))))

// 5. a caller can switch on the refusal without a fallback case, and the record is Equatable
//    and Sendable as it was.
let outcome = AudioTrackInfo.checked(index: -9, language: nil, title: nil, isDefault: false)
var named = "none"
if case .failure(let why) = outcome {
    switch why {
    case .negativeIndex(let i): named = "negative \(i)"
    }
}
check("a caller can name the refusal", named == "negative -9", "got \(named)")

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
