// 1ns-327 runner: the cadence window must prune by time, so a second prune cuts the
// same window a first one did. Build with the packet (cd files && swift run run).
// One line per check, one result line, exit 1 on any failure. No GPU, no media.
import Foundation
import GorAVMetalPresenter

var checks = 0
var failures = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    checks += 1
    if ok { print("\(name) PASS") } else { failures += 1; print("\(name) FAIL \(detail())") }
}

let fps60 = 1.0 / 60.0
let fps30 = 1.0 / 30.0

/// Feeds `seconds` of presents at `period` starting at `start`, with an optional
/// work block (issued -> completed) and a pts advancing at the same period.
@discardableResult
func feed(_ c: inout FrameCadence, start: Double, seconds: Double, period: Double,
          work: Double = 0.002) -> Double {
    let n = Int((seconds / period).rounded())
    var t = start
    for _ in 0..<n {
        t += period
        c.note(issued: t - work, completed: t, pts: t)
    }
    return t
}

// S1: nothing noted, nothing claimed.
do {
    let c = FrameCadence()
    let l = c.lines(now: 10)
    check("S1.empty", c.measuredCadence() == nil && l.interval == nil && l.work == nil,
          "cadence=\(String(describing: c.measuredCadence())) interval=\(String(describing: l.interval))")
}

// S2: a 30-second run is emitted and marked short, not silently absent.
do {
    var c = FrameCadence()
    let t = feed(&c, start: 0, seconds: 30, period: fps60)
    let l = c.lines(now: t)
    check("S2.shortWindow", l.interval?.contains("short=yes") == true && l.work?.contains("short=yes") == true,
          "interval=\(String(describing: l.interval))")
}

// S3: after the first prune the window holds about one window of intervals.
var afterFirst = 0
do {
    var c = FrameCadence()
    let t = feed(&c, start: 0, seconds: 70, period: fps60)
    c.expire(now: t)
    afterFirst = c.count
    check("S3.firstPrune", afterFirst >= 3599 && afterFirst <= 3603, "count=\(afterFirst)")
}

// S4: a second prune cuts the same window. This is the defect: with the base file the
// walk restarts at the first present and the lost prefix makes every later prune keep
// more than the window, so the count grows instead of holding.
do {
    var c = FrameCadence()
    var t = feed(&c, start: 0, seconds: 70, period: fps60)
    c.expire(now: t)
    t = feed(&c, start: t, seconds: 10, period: fps60)
    c.expire(now: t)
    check("S4.secondPrune", c.count >= 3599 && c.count <= 3603,
          "count=\(c.count) firstPrune=\(afterFirst) (base keeps the dropped prefix and grows)")
}

// S5: pruning does not move the session age; that is measured from the first present.
do {
    var c = FrameCadence()
    var t = feed(&c, start: 0, seconds: 70, period: fps60)
    let before = c.windowAge(now: t)
    c.expire(now: t)
    t = feed(&c, start: t, seconds: 10, period: fps60)
    c.expire(now: t)
    check("S5.age", abs(before - 70) < 0.001 && abs(c.windowAge(now: t) - 80) < 0.001,
          "before=\(before) after=\(c.windowAge(now: t))")
}

// S6: the p95 is the window's, not the session's. Thirty slow seconds, then ninety fast
// ones, pruned at 120 s: every slow sample is older than the 60-second window, so the
// p95 belongs to the fast tail. (Thirty slow plus forty fast would leave ten seconds of
// slow samples inside the window, and a p95 of 33 ms would then be the right answer.)
do {
    var c = FrameCadence()
    var t = feed(&c, start: 0, seconds: 30, period: fps30)
    t = feed(&c, start: t, seconds: 90, period: fps60)
    c.expire(now: t)
    let l = c.lines(now: t)
    let p95 = l.interval.flatMap { line -> Double? in
        guard let r = line.range(of: "p95_ms=") else { return nil }
        let rest = line[r.upperBound...]
        return Double(rest.prefix(while: { $0 != " " }))
    }
    check("S6.p95IsWindow", p95 != nil && p95! < 20, "p95_ms=\(String(describing: p95))")
}

// S7: work samples are pruned by the same window, so a slow first frame does not stay
// in the max forever.
do {
    var c = FrameCadence()
    var t = 0.0
    t += fps60
    c.note(issued: t - 0.100, completed: t, pts: t)      // one 100 ms block at the start
    t = feed(&c, start: t, seconds: 70, period: fps60, work: 0.002)
    c.expire(now: t)
    let l = c.lines(now: t)
    let maxMs = l.work.flatMap { line -> Double? in
        guard let r = line.range(of: "max_ms=") else { return nil }
        let rest = line[r.upperBound...]
        return Double(rest.prefix(while: { $0 != " " }))
    }
    check("S7.workWindow", maxMs != nil && maxMs! < 10, "max_ms=\(String(describing: maxMs))")
}

// S8: the interval that straddles the cutoff is still counted once.
do {
    var c = FrameCadence()
    let t = feed(&c, start: 0, seconds: 70, period: fps60)
    c.expire(now: t)
    let l = c.lines(now: t)
    let n = l.interval.flatMap { line -> Int? in
        guard let r = line.range(of: "n=") else { return nil }
        let rest = line[r.upperBound...]
        return Int(rest.prefix(while: { $0.isNumber }))
    }
    check("S8.straddler", n != nil && n == c.count, "n=\(String(describing: n)) count=\(c.count)")
}

// S9: with enough deltas the line names the measured source and carries a cadence.
do {
    var c = FrameCadence()
    let t = feed(&c, start: 0, seconds: 70, period: fps60)
    let l = c.lines(now: t)
    let cadence = c.measuredCadence()
    check("S9.cadenceSrc",
          cadence != nil && abs(cadence! - fps60) < 1e-9
            && l.interval?.contains("cadence_src=pts") == true
            && l.work?.contains("cadence_src=pts") == true,
          "cadence=\(String(describing: cadence))")
}

// S10: too few usable deltas and the line says none, with zero ratios - it never
// invents a cadence from a constant.
do {
    var c = FrameCadence()
    let t = feed(&c, start: 0, seconds: 0.1, period: fps60)   // six presents: five deltas
    let l = c.lines(now: t)
    check("S10.noCadence",
          c.measuredCadence() == nil
            && l.interval?.contains("cadence_src=none") == true
            && l.interval?.contains("p95=0.000c") == true,
          "cadence=\(String(describing: c.measuredCadence())) interval=\(String(describing: l.interval))")
}

print("CADENCE CHECKS n=\(checks) failures=\(failures)")
if failures == 0 {
    print("ALL_CHECKS_PASS n=\(checks)")
    exit(0)
} else {
    print("FAILURES=\(failures) of \(checks)")
    exit(1)
}
