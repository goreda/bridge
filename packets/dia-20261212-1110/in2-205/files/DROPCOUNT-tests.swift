// in2-205 checks: the decoder-level drop count is a named absence, and the pump
// counters stay distinguishable from it even when they are zero.
// Row OBS-F09. Counting runner: success prints ALL_CHECKS_PASS n=<count>; a
// run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

let pump = PumpDropCounters(dropped: 3, outOfOrderDrops: 1, nonFiniteDrops: 2, fencedShows: 4)!
let zeros = PumpDropCounters(dropped: 0, outOfOrderDrops: 0, nonFiniteDrops: 0, fencedShows: 0)!

// S1: the decoder scope is the typed absence, never a number.
check("S1.decoderAbsent",
      dropCountAnswer(for: .decoder, pump: pump) == .absent(.notCarried),
      "got=\(dropCountAnswer(for: .decoder, pump: pump))")

// S2: the pump scope carries the counters it was given.
check("S2.pumpCounters",
      dropCountAnswer(for: .pump, pump: pump) == .counters(pump),
      "got=\(dropCountAnswer(for: .pump, pump: pump))")

// S3: the absence names what it is not.
let reason = DecoderDropCountAbsence.notCarried.description
check("S3.absenceNamesWhatItIsNot",
      reason.contains("outOfOrderDrops") && reason.contains("nonFiniteDrops")
      && reason.contains("not decoder drops"),
      "reason=\(reason)")

// S4: no scope ever answers a decoder question with counters.
var s4 = true
for _ in 0..<4 {
    if dropCountAnswer(for: .decoder, pump: pump).counters != nil { s4 = false }
}
check("S4.neverZeroFilled", s4, "decoder answer carried counters")

// S5: negative counters cannot be constructed.
check("S5.negativeRefused",
      PumpDropCounters(dropped: -1, outOfOrderDrops: 0, nonFiniteDrops: 0, fencedShows: 0) == nil
      && PumpDropCounters(dropped: 0, outOfOrderDrops: 0, nonFiniteDrops: 0, fencedShows: -5) == nil,
      "negative counts were accepted")

// S6: an all-zero pump report is still a carried report, not an absence.
check("S6.zeroIsCarried",
      dropCountAnswer(for: .pump, pump: zeros) == .counters(zeros)
      && dropCountAnswer(for: .pump, pump: zeros).counters?.dropped == 0,
      "got=\(dropCountAnswer(for: .pump, pump: zeros))")

// S7: a zero pump report and the decoder absence are different answers.
check("S7.zeroIsNotAbsent",
      dropCountAnswer(for: .pump, pump: zeros) != dropCountAnswer(for: .decoder, pump: zeros),
      "the two answers compare equal")

// S8: the scope raw values are the words the question uses.
check("S8.scopeRawValues",
      DropCountScope.decoder.rawValue == "decoder" && DropCountScope.pump.rawValue == "pump"
      && DropCountScope.allCases.count == 2,
      "raws=\(DropCountScope.allCases.map(\.rawValue))")

// S9: the pump field names are PumpStats' own names.
check("S9.pumpFieldNames",
      PumpDropField.dropped.rawValue == "dropped"
      && PumpDropField.outOfOrderDrops.rawValue == "outOfOrderDrops"
      && PumpDropField.nonFiniteDrops.rawValue == "nonFiniteDrops"
      && PumpDropField.fencedShows.rawValue == "fencedShows"
      && PumpDropField.allCases.count == 4,
      "raws=\(PumpDropField.allCases.map(\.rawValue))")

// S10: the accessors agree with the case.
check("S10.accessors",
      dropCountAnswer(for: .decoder, pump: pump).counters == nil
      && dropCountAnswer(for: .decoder, pump: pump).absence == .notCarried
      && dropCountAnswer(for: .pump, pump: pump).absence == nil
      && dropCountAnswer(for: .pump, pump: pump).counters == pump,
      "accessors disagree with the case")

// S11: value(for:) returns each counter by name.
check("S11.valueByField",
      PumpDropField.allCases.map { pump.value(for: $0) } == [3, 1, 2, 4],
      "values=\(PumpDropField.allCases.map { pump.value(for: $0) })")

// S12: the decoder absence is the same value on every call - no per-call drift.
check("S12.stableAbsence",
      dropCountAnswer(for: .decoder, pump: pump) == dropCountAnswer(for: .decoder, pump: zeros)
      && dropCountAnswer(for: .decoder, pump: pump).absence?.description == reason,
      "absence drifted between calls")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
