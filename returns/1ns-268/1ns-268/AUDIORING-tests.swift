import Foundation
import GorAVPlaybackCore

// 1ns-268 (audio-ring-drops) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum AUDIORINGRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func receipt(droppedFrames: UInt64, droppedBytes: UInt64,
                        partialTailDrops: UInt64 = 0, underrunFrames: UInt64 = 0,
                        consumedFrames: UInt64 = 0, pushedFrames: UInt64 = 0,
                        droppedAnything: Bool = false) -> PCMRingReceipt {
        PCMRingReceipt(generation: 1, requestedBytes: 0, admittedBytes: 0,
                       droppedBytes: droppedBytes, partialTailDrops: partialTailDrops,
                       pushedFrames: pushedFrames, droppedFrames: droppedFrames,
                       consumedFrames: consumedFrames, underrunFrames: underrunFrames,
                       pushCount: 0, maxPushFrames: 0, maxAvailAfterPushFrames: 0,
                       droppedAnything: droppedAnything)
    }

    static func main() {
        // S1 no receipt for the current generation is unavailable, not a zero
        check(audioRingDrops(nil) == .success(.unavailable), "S1 nil receipt is unavailable")

        // S2 a clean receipt reports four zeros - zero is a value here
        check(audioRingDrops(receipt(droppedFrames: 0, droppedBytes: 0))
              == .success(.counts(droppedFrames: 0, droppedBytes: 0, partialTailDrops: 0, underrunFrames: 0)),
              "S2 clean receipt is four zeros")

        // S3 a receipt with drops carries the counts exactly
        check(audioRingDrops(receipt(droppedFrames: 3, droppedBytes: 12, underrunFrames: 2))
              == .success(.counts(droppedFrames: 3, droppedBytes: 12, partialTailDrops: 0, underrunFrames: 2)),
              "S3 drops carried exactly")

        // S4 partial tails are carried as tails, never as frames
        check(audioRingDrops(receipt(droppedFrames: 0, droppedBytes: 3, partialTailDrops: 1))
              == .success(.counts(droppedFrames: 0, droppedBytes: 3, partialTailDrops: 1, underrunFrames: 0)),
              "S4 tails are not frames")

        // S5 underruns are carried beside the drops, not summed into them
        check(audioRingDrops(receipt(droppedFrames: 1, droppedBytes: 4, underrunFrames: 9))
              == .success(.counts(droppedFrames: 1, droppedBytes: 4, partialTailDrops: 0, underrunFrames: 9)),
              "S5 underruns carried beside")

        // S6 a receipt claiming more dropped frames than dropped bytes is impossible and refused
        check(audioRingDrops(receipt(droppedFrames: 10, droppedBytes: 8))
              == .failure(.inconsistentReceipt(droppedFrames: 10, droppedBytes: 8)),
              "S6 impossible receipt refused")

        // S7 the exact boundary - two frames, eight bytes - is consistent
        check(audioRingDrops(receipt(droppedFrames: 2, droppedBytes: 8))
              == .success(.counts(droppedFrames: 2, droppedBytes: 8, partialTailDrops: 0, underrunFrames: 0)),
              "S7 exact boundary accepted")

        // S8 bytes above the frame minimum are tails, and that is consistent
        check(audioRingDrops(receipt(droppedFrames: 1, droppedBytes: 7, partialTailDrops: 3))
              == .success(.counts(droppedFrames: 1, droppedBytes: 7, partialTailDrops: 3, underrunFrames: 0)),
              "S8 frame plus tails accepted")

        // S9 the sticky latch is not a count: droppedAnything true with zero counts reads as zeros
        check(audioRingDrops(receipt(droppedFrames: 0, droppedBytes: 0, droppedAnything: true))
              == .success(.counts(droppedFrames: 0, droppedBytes: 0, partialTailDrops: 0, underrunFrames: 0)),
              "S9 the latch is not a count")

        // S10 a second impossible receipt is refused carrying its own numbers,
        // so the caller sees what the source claimed rather than a generic error
        check(audioRingDrops(receipt(droppedFrames: 5, droppedBytes: 4))
              == .failure(.inconsistentReceipt(droppedFrames: 5, droppedBytes: 4)),
              "S10 refusal carries its own numbers")

        // S11 the reading is over the drop counts only: other fields do not change it
        check(audioRingDrops(receipt(droppedFrames: 2, droppedBytes: 8, consumedFrames: 1000, pushedFrames: 2000))
              == audioRingDrops(receipt(droppedFrames: 2, droppedBytes: 8, consumedFrames: 0, pushedFrames: 0)),
              "S11 other fields do not change the reading")

        // S12 a busy but clean ring still reads as four zeros
        check(audioRingDrops(receipt(droppedFrames: 0, droppedBytes: 0, consumedFrames: 50000, pushedFrames: 50000))
              == .success(.counts(droppedFrames: 0, droppedBytes: 0, partialTailDrops: 0, underrunFrames: 0)),
              "S12 busy clean ring is four zeros")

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
    static func main() { AUDIORINGRunner.main() }
}
