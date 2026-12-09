import Foundation
import GorAVPlaybackCore
typealias C = SeekTagAdapter.Counters
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
// Scripted sampler: step i returns script[min(i,last)]; virtual clock advances 20 ms per sleep.
final class Rig: @unchecked Sendable {
    var i = 0; var t: Duration = .zero; let script: [SeekGateSample]
    init(_ s: [SeekGateSample]) { script = s }
    func sample() -> SeekGateSample { let s = script[min(i, script.count - 1)]; i += 1; return s }
}
func run(_ script: [SeekGateSample], base: C = C(), window: Double = 10.0, comparison: GatePollComparison = .atLeast) async -> (SeekGateResult, Int) {
    let r = Rig(script)
    let res = await SeekGateDriver.run(seconds: 8, baseline: base, gateWindowSeconds: window, comparison: comparison,
        sample: { r.sample() }, elapsed: { r.t }, sleep: { r.t += .milliseconds(20) })
    return (res, r.i)
}
func S(_ c: C, torn: Bool = false, cancelled: Bool = false) -> SeekGateSample { SeekGateSample(counters: c, tornDown: torn, cancelled: cancelled) }
let base = C(shown: 100, submitted: 120, nilSubmitIDs: 0, refusalCount: 3, stalePulls: 0)
// 1 frame shown after 5 polls -> presented
var sc = (0..<5).map { _ in S(base) } + [S(C(shown: 101, submitted: 121, refusalCount: 3))]
var r = await run(sc, base: base)
check(r.0 == .presented && r.1 == 6, "frame shown on 6th poll -> presented", "\(r)")
// 2 RUN4 shape: alive, nothing presentable, deadline -> frame0Timeout at >= 10 s (500 polls of 20 ms = 10.0 s exactly)
r = await run([S(base)], base: base)
check(r.0 == .failed(reason: "frame0Timeout"), "RUN4: alive, nothing shown -> frame0Timeout", "\(r)")
check(r.1 == 501, "timeout fires on the poll at elapsed == 10.0 s (>=, open)", "polls=\(r.1)")
// 3 RUN5 shape: torn down, frames submitted, no refusal -> rearm nil anchor
r = await run([S(base), S(C(shown: 100, submitted: 124, refusalCount: 3), torn: true)], base: base)
check(r.0 == .rearmNilAnchor, "RUN5: teardown with 4 submitted, none refused -> rearmNilAnchor", "\(r)")
// 4 teardown with nothing submitted -> failed
r = await run([S(base, torn: true)], base: base)
check(r.0 == .failed(reason: "frame0UnavailableAtTeardown"), "teardown, nothing submitted -> frame0UnavailableAtTeardown", "\(r)")
// 5 teardown with a refusal -> failed
r = await run([S(C(shown: 100, submitted: 124, refusalCount: 4), torn: true)], base: base)
check(r.0 == .failed(reason: "frame0UnavailableAtTeardown"), "teardown with a refusal -> frame0UnavailableAtTeardown", "\(r)")
// 6 cancelled
r = await run([S(base), S(base, cancelled: true)], base: base)
check(r.0 == .cancelled, "cancel -> cancelled", "\(r)")
// 7 shown wins over teardown
r = await run([S(C(shown: 101, submitted: 121, refusalCount: 3), torn: true)], base: base)
check(r.0 == .presented, "shown > 0 beats teardown", "\(r)")
// in2-145: comparison parameter
r = await run([S(base)], base: base, comparison: .atLeast)
check(r.0 == .failed(reason: "frame0Timeout") && r.1 == 501, "explicit .atLeast: fails at elapsed == 10.0 s", "\(r)")
r = await run([S(base)], base: base, comparison: .greaterThan)
check(r.0 == .failed(reason: "frame0Timeout") && r.1 == 502, "greaterThan: waits at 10.0 s, fails on the next poll (10.02 s)", "\(r)")
r = await run([S(base), S(base)] + (0..<498).map { _ in S(base) } + [S(C(shown: 101, submitted: 121, refusalCount: 3))], base: base, comparison: .greaterThan)
check(r.0 == .presented, "greaterThan: a frame at exactly 10.0 s still counts as presented", "\(r)")
print(failures == 0 ? "ALL PASS" : "FAILURES \(failures)")
exit(failures == 0 ? 0 : 1)
