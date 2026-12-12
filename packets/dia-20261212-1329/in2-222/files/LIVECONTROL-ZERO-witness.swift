import Foundation

// in2-222 witness: zero and nil are two different answers, and the live-control path answers zero.
// The caller applies `returned` as the gamma it writes; `nil` means "no proposal this call", while
// `0` means "gamma is zero". A stream that never qualifies must not be told its gamma is zero.

var checks = 0, failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String) {
    checks += 1; if !ok { failures += 1 }
    print("\(ok ? "ok  " : "FAIL") \(name): \(detail)")
}
func s(_ v: Double?) -> String { v.map { String(format: "%.4g", $0) } ?? "nil" }

func cfg(qualified: Bool) -> LiveControlConfig {
    LiveControlConfig(initialGamma: 0, qualified: qualified, rate: 0.5, staleAge: 0.5,
                      callbackGap: 0.2, referenceInterval: 0.1, retention: 0.5, maxSettlementSamples: 4,
                      classifyCut: { _, _ in nil },
                      settled: { _ in false },
                      target: { p, _ in p.pbs },
                      velocity: { _, _, _ in 0 },
                      feed: nil)
}

let p1 = LiveControlProfile(doc: "d", id: 1, t: 1.0, pts: 1.0, pbs: 0.5)

// 1. an invalid observation asks for nothing
var a1 = LiveControlActuator(config: cfg(qualified: true))
let d1 = a1.observe(nil)
check("invalid observation proposes nothing", d1.returned == nil, "returned \(s(d1.returned))")

// 2. an unqualified stream (the archive.org case) asks for nothing - it does not ask for zero
var a2 = LiveControlActuator(config: cfg(qualified: false))
let d2 = a2.observe(p1)
check("unqualified stream proposes nothing", d2.returned == nil, "returned \(s(d2.returned)), reason \(d2.reason ?? "-")")

// 3. a repeated profile asks for nothing
var a3 = LiveControlActuator(config: cfg(qualified: true))
_ = a3.observe(p1)
let d3 = a3.observe(p1)
check("repeated profile proposes nothing", d3.returned == nil, "returned \(s(d3.returned)), reason \(d3.reason ?? "-")")

// 4. guard: a tick with no ready target proposes nothing (this holds today and must keep holding)
var a4 = LiveControlActuator(config: cfg(qualified: true))
let d4 = a4.tick(1.0)
check("tick with no target proposes nothing", d4.returned == nil, "returned \(s(d4.returned))")

print(failures == 0 ? "ALL_CHECKS_PASS n=\(checks)" : "FAILURES \(failures)/\(checks)")
exit(failures == 0 ? 0 : 1)
