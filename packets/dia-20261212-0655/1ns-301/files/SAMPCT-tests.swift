import Foundation
import GorAVSubtitles

// 1ns-301 (a refusal the producer could not count is now counted where it happens).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum SampctRunner {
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

        // C1 a fresh producer has counted nothing
        let fresh = SubtitleCueProducer(session: 5)
        check(fresh.sampleCounters.delivered == 0 && fresh.sampleCounters.steady == 0
              && fresh.sampleCounters.refused == 0 && fresh.sampleCounters.withoutBatch == 0,
              "C1 a fresh producer has counted nothing")

        // C2 a delivered sample counts as delivered, not as a refusal
        var p2 = SubtitleCueProducer(session: 5)
        let _ = p2.sampleOutcome(session: 5, generation: 0, filmTime: 2, controller: c)
        check(p2.sampleCounters.delivered == 1 && p2.sampleCounters.refused == 0
              && p2.sampleCounters.withoutBatch == 0, "C2 a delivered sample counts as delivered")

        // C3 a quiet frame counts as steady
        var p3 = SubtitleCueProducer(session: 5)
        let _ = p3.sampleOutcome(session: 5, generation: 0, filmTime: 10, controller: c)
        check(p3.sampleCounters.steady == 1 && p3.sampleCounters.refused == 0,
              "C3 a quiet frame counts as steady")

        // C4 a closed producer counts the refusal it names
        var p4 = SubtitleCueProducer(session: 5)
        let _ = p4.close()
        let _ = p4.sampleOutcome(session: 5, generation: 0, filmTime: 2, controller: c)
        check(p4.sampleCounters.closed == 1 && p4.sampleCounters.refused == 1,
              "C4 a closed producer counts the refusal")

        // C5 another session's clock is counted
        var p5 = SubtitleCueProducer(session: 5)
        let _ = p5.sampleOutcome(session: 9, generation: 0, filmTime: 2, controller: c)
        check(p5.sampleCounters.foreignSession == 1, "C5 another session's clock is counted")

        // C6 a stale generation is counted
        var p6 = SubtitleCueProducer(session: 5)
        let _ = p6.sampleOutcome(session: 5, generation: 3, filmTime: 2, controller: c)
        check(p6.sampleCounters.staleGeneration == 1, "C6 a stale generation is counted")

        // C7 a NaN film clock is counted - the fault the output's own counter cannot see on this path
        var p7 = SubtitleCueProducer(session: 5)
        let _ = p7.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c)
        check(p7.sampleCounters.nonFiniteFilmTime == 1,
              "C7 a NaN film clock is counted where the fault happens")

        // C8 an infinite film clock adds to the same count
        let _ = p7.sampleOutcome(session: 5, generation: 0, filmTime: .infinity, controller: c)
        check(p7.sampleCounters.nonFiniteFilmTime == 2,
              "C8 an infinite film clock adds to the same count")

        // C9 refused is the sum of the five refusal counters
        var p9 = SubtitleCueProducer(session: 5)
        let _ = p9.sampleOutcome(session: 9, generation: 0, filmTime: 2, controller: c)
        let _ = p9.sampleOutcome(session: 5, generation: 3, filmTime: 2, controller: c)
        let _ = p9.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c)
        check(p9.sampleCounters.refused == 3
              && p9.sampleCounters.refused == p9.sampleCounters.closed + p9.sampleCounters.foreignSession
                 + p9.sampleCounters.staleGeneration + p9.sampleCounters.nonFiniteFilmTime
                 + p9.sampleCounters.sequenceExhausted,
              "C9 refused is the sum of the five refusal counters")

        // C10 withoutBatch is the refusals and the quiet frames together
        var p10 = SubtitleCueProducer(session: 5)
        let _ = p10.sampleOutcome(session: 5, generation: 0, filmTime: 10, controller: c)
        let _ = p10.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c)
        check(p10.sampleCounters.withoutBatch == 2 && p10.sampleCounters.refused == 1
              && p10.sampleCounters.steady == 1,
              "C10 withoutBatch counts refusals and quiet frames")

        // C11 sample counts through the same counters, so the nil answer and the count never disagree
        var p11 = SubtitleCueProducer(session: 5)
        let _ = p11.sample(session: 5, generation: 0, filmTime: 2, controller: c)
        let _ = p11.sample(session: 5, generation: 0, filmTime: .nan, controller: c)
        check(p11.sampleCounters.delivered == 1 && p11.sampleCounters.nonFiniteFilmTime == 1
              && p11.sampleCounters.refused == 1,
              "C11 sample counts through the same counters")

        // C12 the counters belong to one producer, not to the type
        var p12 = SubtitleCueProducer(session: 5)
        let _ = p12.sampleOutcome(session: 5, generation: 0, filmTime: .nan, controller: c)
        let other = SubtitleCueProducer(session: 5)
        check(other.sampleCounters.refused == 0 && other.sampleCounters.nonFiniteFilmTime == 0,
              "C12 the counters belong to one producer")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SampctRunner.main() } }
