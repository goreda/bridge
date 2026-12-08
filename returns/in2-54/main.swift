import Foundation
import GorAVCore

final class Counter: @unchecked Sendable { var passes = 0; var failures = 0 }
let counter = Counter()
func check(_ got: Double, _ want: Double, _ name: String) {
    let ok = got == want || (got.isNaN && want.isNaN)
    print("\(ok ? "PASS" : "FAIL") \(name): got \(got), want \(want)")
    if ok { counter.passes += 1 } else { counter.failures += 1 }
}
func r(_ c: Double, _ d: Double, _ dur: Double?) -> Double { SeekTarget.resolve(current: c, delta: d, duration: dur) }

// packet cases
check(r(5, -20, 100), 0, "-20 at 5 s clamps to 0")
check(r(90, 60, 100), 100, "+60 past the end gives duration")
check(r(5, -20, nil), 0, "nil duration still clamps at 0")
check(r(5, 60, nil), 65, "nil duration has no upper bound")
check(r(5, .nan, 100), 5, "NaN delta gives current")
check(r(5, .infinity, 100), 5, "+inf delta gives current")
check(r(5, -.infinity, 100), 5, "-inf delta gives current")
check(r(.nan, 10, 100), .nan, "NaN current gives current (NaN)")
check(r(.infinity, 10, 100), .infinity, "+inf current gives current (+inf)")
check(r(-.infinity, 10, 100), -.infinity, "-inf current gives current (-inf)")
check(r(5, 10, .nan), 5, "NaN duration gives current")
check(r(5, 10, .infinity), 5, "+inf duration gives current")
check(r(5, 0, 100), 5, "delta 0 inside the range gives current")
check(r(150, 0, 100), 100, "current already past duration, delta 0: duration")
check(r(150, -10, 100), 100, "current past duration, -10 still past: duration")
check(r(150, -80, 100), 70, "current past duration, -80 lands inside: 70")
check(r(150, 10, 100), 100, "current past duration, +10: duration")

// boundaries and ordinary moves
check(r(10, 15, 100), 25, "plain forward move")
check(r(40, -15, 100), 25, "plain backward move")
check(r(90, 10, 100), 100, "lands exactly on duration")
check(r(10, -10, 100), 0, "lands exactly on 0")
check(r(0, 0, 0), 0, "zero duration, zero delta: 0")
check(r(0, 5, 0), 0, "zero duration, +5: 0")
check(r(-5, 3, 100), 0, "negative current, still below 0 after delta: 0")
check(r(-5, 20, 100), 15, "negative current, delta brings it inside: 15")
check(r(0, 5, nil), 5, "nil duration from 0")
check(r(5, 10, -1), 0, "negative duration: empty range, 0")
check(r(1e308, 1e308, nil), 1e308, "sum overflows to inf: current")
check(r(1e308, 1e308, 100), 1e308, "sum overflows to inf with duration: current")
check(r(5, -1e308, 100), 0, "huge negative delta: 0")
check(r(5, 1e308, 100), 100, "huge positive delta: duration")
check(r(5, 1e308, nil), 1e308 + 5, "huge positive delta, nil duration: finite sum")

print("")
print("TOTAL checks=\(counter.passes + counter.failures) passed=\(counter.passes) failed=\(counter.failures)")
print(counter.failures == 0 ? "ALL PASS" : "FAILURES")
exit(counter.failures == 0 ? 0 : 1)
