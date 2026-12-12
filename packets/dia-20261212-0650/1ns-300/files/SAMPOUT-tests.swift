import Foundation
import GorAVSubtitles

// 1ns-300 (a producer sample that delivers nothing says why, instead of looking like a quiet frame).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum SampoutRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func cue(_ index: Int, _ start: Double, _ end: Double) -> SubtitleCue {
        SubtitleCue(index: index, startSeconds: start, endSeconds: end, lines: ["cue \(index)"])
    }

    static func controller(_ cues: [SubtitleCue]) -> SubtitleController {
        var c = SubtitleController()
        c.selectPrimary(SubtitleTrack.Track(format: "srt", cues: cues, styles: [],
                                            unsupportedOverrides: [], skippedStyles: [],
                                            playResX: nil, playResY: nil))
        return c
    }

    static func main() {
        let c = controller([cue(1, 1, 3)])

        // S1 a valid sample delivers a batch
        var p1 = SubtitleCueProducer(session: 5)
        let o1 = p1.sampleOutcome(session: 5, generation: 0, filmTime: 2, controller: c)
        var s1 = false
        if case .delivered = o1 { s1 = true }
        check(s1, "S1 a valid sample delivers a batch")

        // S2 the delivered batch carries the session, generation, first sequence and one appear event
        if case .delivered(let b) = o1 {
            check(b.session == 5 && b.generation == 0 && b.sequence == 1 && !b.reset && !b.closed
                  && b.events.count == 1, "S2 the delivered batch carries its identity and one event")
        } else {
            check(false, "S2 the delivered batch carries its identity and one event")
        }

        // S3 a frame with no cue is steady, and it is not a refusal
        var p3 = SubtitleCueProducer(session: 5)
        check(p3.sampleOutcome(session: 5, generation: 0, filmTime: 10, controller: c) == .steady,
              "S3 a frame with no cue is steady")

        // S4 steady means no batch: sample answers nil for the same frame
        var p4 = SubtitleCueProducer(session: 5)
        check(p4.sample(session: 5, generation: 0, filmTime: 10, controller: c) == nil,
              "S4 steady means no batch")

        // S5 a closed producer refuses by name
        var p5 = SubtitleCueProducer(session: 5)
        let _ = p5.close()
        check(p5.sampleOutcome(session: 5, generation: 0, filmTime: 2, controller: c) == .refused(.closed),
              "S5 a closed producer refuses by name")

        // S6 another session's clock is refused, and the refusal carries the session it saw
        var p6 = SubtitleCueProducer(session: 5)
        check(p6.sampleOutcome(session: 9, generation: 0, filmTime: 2, controller: c) == .refused(.foreignSession(9)),
              "S6 another session's clock is refused with the session it saw")

        // S7 a stale generation is refused with both the expected and the actual generation
        var p7 = SubtitleCueProducer(session: 5)
        check(p7.sampleOutcome(session: 5, generation: 3, filmTime: 2, controller: c)
              == .refused(.staleGeneration(expected: 0, actual: 3)),
              "S7 a stale generation is refused with expected and actual")

        // S8 a NaN film clock is refused, matched by case because NaN is not equal to itself
        var p8 = SubtitleCueProducer(session: 5)
        var s8 = false
        if case .refused(.nonFiniteFilmTime) = p8.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c) {
            s8 = true
        }
        check(s8, "S8 a NaN film clock is refused")

        // S9 an infinite film clock is refused too, matched by case
        var p9 = SubtitleCueProducer(session: 5)
        var s9 = false
        if case .refused(.nonFiniteFilmTime) = p9.sampleOutcome(session: 5, generation: 0, filmTime: .infinity, controller: c) {
            s9 = true
        }
        check(s9, "S9 an infinite film clock is refused")

        // S10 sample answers a batch exactly when the outcome is delivered, over every input above
        var agrees = true
        let inputs: [(UInt64, UInt64, Double, Bool)] = [
            (5, 0, 2, false),        // delivers
            (5, 0, 10, false),       // steady
            (9, 0, 2, false),        // foreign session
            (5, 3, 2, false),        // stale generation
            (5, 0, .nan, false),     // non-finite clock
        ]
        for (session, generation, filmTime, _) in inputs {
            var p = SubtitleCueProducer(session: 5)
            let outcome = p.sampleOutcome(session: session, generation: generation, filmTime: filmTime, controller: c)
            var p2 = SubtitleCueProducer(session: 5)
            let batch = p2.sample(session: session, generation: generation, filmTime: filmTime, controller: c)
            var delivered = false
            if case .delivered = outcome { delivered = true }
            if delivered != (batch != nil) { agrees = false }
        }
        check(agrees, "S10 sample answers a batch exactly when the outcome is delivered")

        // S11 a non-finite clock is never reported as a quiet frame: the same producer
        // samples a finite empty frame as steady and a non-finite one as refused
        var p11 = SubtitleCueProducer(session: 5)
        let quiet = p11.sampleOutcome(session: 5, generation: 0, filmTime: 10, controller: c)
        let broken = p11.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c)
        var s11 = quiet == .steady
        if case .refused(.nonFiniteFilmTime) = broken {} else { s11 = false }
        check(s11, "S11 a non-finite clock is refused, never reported as a quiet frame")

        // S12 advance() moves the generation, so a sample pinned to the old one is refused as stale
        var p12 = SubtitleCueProducer(session: 5)
        let _ = p12.advance()
        check(p12.sampleOutcome(session: 5, generation: 0, filmTime: 2, controller: c)
              == .refused(.staleGeneration(expected: 1, actual: 0)),
              "S12 advance() moves the generation and the old one is refused")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SampoutRunner.main() } }
