import Foundation
import GorAVSubtitles

// Acceptance for 1ns-325: a refused sample names why it was refused.
// Base arm: this file does not compile against the base SubtitleCueDelivery.swift, because
// SampleRefusal and lastRefusal do not exist there - the red arm is by construction.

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

let controller = SubtitleController()
var producer = SubtitleCueProducer(session: 5)

// 1. a batch from another session is named, not silently dropped
check("foreign session is named",
      producer.sample(session: 9, generation: 0, filmTime: 1.0, controller: controller) == nil)
check("foreign session refusal carries both sessions",
      producer.lastRefusal == .foreignSession(expected: 5, received: 9))

// 2. a stale generation is named
check("stale generation is named",
      producer.sample(session: 5, generation: 1, filmTime: 1.0, controller: controller) == nil)
check("stale generation refusal carries both generations",
      producer.lastRefusal == .staleGeneration(expected: 0, received: 1))

// 3. a non-finite film time is named
check("non-finite film time is named",
      producer.sample(session: 5, generation: 0, filmTime: .nan, controller: controller) == nil)
check("non-finite refusal is its own case", producer.lastRefusal == .nonFiniteFilmTime)

// 4. a valid call with no cue due is not a refusal: nil batch, no refusal
check("a valid call with nothing to show returns nil",
      producer.sample(session: 5, generation: 0, filmTime: 2.0, controller: controller) == nil)
check("nothing to show clears the refusal", producer.lastRefusal == nil)

// 5. a closed producer is named, and closing is terminal
let terminal = producer.close()
check("close returns a terminal batch", terminal?.closed == true)
check("a sample after close is named",
      producer.sample(session: 5, generation: 0, filmTime: 3.0, controller: controller) == nil)
check("the closed refusal is its own case", producer.lastRefusal == .closed)

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
