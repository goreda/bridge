// 1ns-165: port of the returns/in2-54 main.swift checks (SeekTarget.resolve,
// backlog G-014: CMD-seek relative forms) into the existing gorav
// seek-contract-tests target, in the style of the target: chk(name, cond)
// prints PASS/FAIL and folds the verdict into the running FNV-1a digest
// (scripts/ci/seek-determinism.sh byte-compares DIGEST lines across runs).
//
// The module under test is the lab file SeekTarget.swift (returns/in2-54),
// carried byte-identical as a target source. No product file is changed.
// Unqualified SeekTarget HERE binds to the carried lab enum; the existing
// contract checks now name the product type GorAVNativeProbeKit.SeekTarget
// explicitly (3 one-token qualifications in SeekContractTests.swift).
import Foundation

enum SeekTargetResolvePortChecks {
    private static func r(_ c: Double, _ d: Double, _ dur: Double?) -> Double {
        SeekTarget.resolve(current: c, delta: d, duration: dur)
    }
    private static func chkGot(_ got: Double, _ want: Double, _ name: String) {
        chk("seektarget.resolve: " + name, got == want || (got.isNaN && want.isNaN))
    }
    static func run() {
        // packet cases
        chkGot(r(5, -20, 100), 0, "-20 at 5 s clamps to 0")
        chkGot(r(90, 60, 100), 100, "+60 past the end gives duration")
        chkGot(r(5, -20, nil), 0, "nil duration still clamps at 0")
        chkGot(r(5, 60, nil), 65, "nil duration has no upper bound")
        chkGot(r(5, .nan, 100), 5, "NaN delta gives current")
        chkGot(r(5, .infinity, 100), 5, "+inf delta gives current")
        chkGot(r(5, -.infinity, 100), 5, "-inf delta gives current")
        chkGot(r(.nan, 10, 100), .nan, "NaN current gives current (NaN)")
        chkGot(r(.infinity, 10, 100), .infinity, "+inf current gives current (+inf)")
        chkGot(r(-.infinity, 10, 100), -.infinity, "-inf current gives current (-inf)")
        chkGot(r(5, 10, .nan), 5, "NaN duration gives current")
        chkGot(r(5, 10, .infinity), 5, "+inf duration gives current")
        chkGot(r(5, 0, 100), 5, "delta 0 inside the range gives current")
        chkGot(r(150, 0, 100), 100, "current already past duration, delta 0: duration")
        chkGot(r(150, -10, 100), 100, "current past duration, -10 still past: duration")
        chkGot(r(150, -80, 100), 70, "current past duration, -80 lands inside: 70")
        chkGot(r(150, 10, 100), 100, "current past duration, +10: duration")
        // boundaries and ordinary moves
        chkGot(r(10, 15, 100), 25, "plain forward move")
        chkGot(r(40, -15, 100), 25, "plain backward move")
        chkGot(r(90, 10, 100), 100, "lands exactly on duration")
        chkGot(r(10, -10, 100), 0, "lands exactly on 0")
        chkGot(r(0, 0, 0), 0, "zero duration, zero delta: 0")
        chkGot(r(0, 5, 0), 0, "zero duration, +5: 0")
        chkGot(r(-5, 3, 100), 0, "negative current, still below 0 after delta: 0")
        chkGot(r(-5, 20, 100), 15, "negative current, delta brings it inside: 15")
        chkGot(r(0, 5, nil), 5, "nil duration from 0")
        chkGot(r(5, 10, -1), 0, "negative duration: empty range, 0")
        chkGot(r(1e308, 1e308, nil), 1e308, "sum overflows to inf: current")
        chkGot(r(1e308, 1e308, 100), 1e308, "sum overflows to inf with duration: current")
        chkGot(r(5, -1e308, 100), 0, "huge negative delta: 0")
        chkGot(r(5, 1e308, 100), 100, "huge positive delta: duration")
        chkGot(r(5, 1e308, nil), 1e308 + 5, "huge positive delta, nil duration: finite sum")
    }
}
