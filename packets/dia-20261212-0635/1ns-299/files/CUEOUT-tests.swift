import Foundation
import GorAVSubtitles

// 1ns-299 (a packet that produces no cue says why, instead of looking like a packet with no cue).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum CueOutRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let srt = EmbeddedCueDecoder(codec: .srt, header: nil)
    static let vtt = EmbeddedCueDecoder(codec: .webvtt, header: nil)
    static let ass = EmbeddedCueDecoder(codec: .ass, header: nil)

    static func data(_ s: String) -> Data { Data(s.utf8) }

    static func main() {
        // S1 a valid SRT packet yields an event and no refusal
        let srtOut = srt.cueOutcome(payload: data("hello there"), pts: 1, duration: 2)
        var srtOK = false
        if case .success(let events) = srtOut { srtOK = events.count == 1 }
        check(srtOK, "S1 a valid SRT packet yields an event")
        // S2 a valid VTT packet yields an event
        let vttOut = vtt.cueOutcome(payload: data("second cue"), pts: 1, duration: 2)
        var vttOK = false
        if case .success(let events) = vttOut { vttOK = events.count == 1 }
        check(vttOK, "S2 a valid VTT packet yields an event")
        // S3 a valid ASS packet yields exactly one cue
        let assOut = ass.cueOutcome(
            payload: data("0,0,Default,,0,0,0,,the ass line"), pts: 1, duration: 2)
        var assOK = false
        if case .success(let events) = assOut { assOK = events.count == 1 }
        check(assOK, "S3 a valid ASS packet yields one cue")
        // S4 a non-positive duration is named
        check(srt.cueOutcome(payload: data("x"), pts: 1, duration: 0)
                == .failure(.nonPositiveDuration(0)),
              "S4 a zero duration is named")
        // S5 a non-finite time is named (matched by case: NaN is not equal to itself)
        var nanNamed = false
        if case .failure(.nonFiniteTime) = srt.cueOutcome(payload: data("x"), pts: .nan, duration: 1) {
            nanNamed = true
        }
        check(nanNamed, "S5 a NaN pts is named")
        // S6 an empty payload is named
        check(srt.cueOutcome(payload: Data(), pts: 1, duration: 1) == .failure(.emptyPayload),
              "S6 an empty packet is named")
        // S7 bytes that are not UTF-8 are named, with their count
        check(srt.cueOutcome(payload: Data([0xFF, 0xFE, 0xFD]), pts: 1, duration: 1)
                == .failure(.invalidUTF8(bytes: 3)),
              "S7 invalid UTF-8 is named with its byte count")
        // S8 a packet of blank lines carries no cue text
        check(srt.cueOutcome(payload: data("   \n\n  \n"), pts: 1, duration: 1)
                == .failure(.noCueText),
              "S8 a blank packet carries no cue text")
        // S9 a multi-line ASS event is named
        check(ass.cueOutcome(payload: data("0,0,Default,,0,0,0,,line one\nline two"),
                             pts: 1, duration: 1) == .failure(.multiLineEvent),
              "S9 a multi-line event is named")
        // S10 a wrong field count is named with the count it saw
        check(ass.cueOutcome(payload: data("0,0,Default"), pts: 1, duration: 1)
                == .failure(.wrongFieldCount(3)),
              "S10 a wrong field count is named")
        // S11 cues() returns [] exactly when cueOutcome fails
        let cases: [(Data, Double, Double)] = [(data("hello"), 1, 1), (Data(), 1, 1),
                                               (data("x"), 1, 0), (data("   \n"), 1, 1),
                                               (Data([0xFF]), 1, 1)]
        var agrees = true
        for (d, p, du) in cases {
            let empty = srt.cues(payload: d, pts: p, duration: du).isEmpty
            var failed2 = false
            if case .failure = srt.cueOutcome(payload: d, pts: p, duration: du) { failed2 = true }
            if empty != failed2 { agrees = false }
        }
        check(agrees, "S11 cues() is empty exactly when cueOutcome fails")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { CueOutRunner.main() } }
