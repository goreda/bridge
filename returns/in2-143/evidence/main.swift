import Foundation
var fails = 0, n = 0
let vals: [Double] = [0, -0.0, 1, 1.0000000001, 59.5, 120, .nan, .infinity, -.infinity, 1e308, 5e-324]
func snap(_ t: Double, _ d: Double, _ p: Double) -> PollSnapshot {
    PollSnapshot(time: t, duration: d, progress: p, volume: 0.5, torrentStopped: false, boundsWidth: 100, boundsHeight: 50)
}
for t0 in vals { for t1 in vals { for d0 in [vals[0], vals[2], vals[6]] { for p0 in [vals[0], vals[3], vals[6]] {
    for (d1, p1) in [(d0, p0), (vals[2], p0), (d0, vals[3])] {
        let a = PollApplyGate.SidebarKey(time: t0, duration: d0, progress: p0)
        let b = PollApplyGate.SidebarKey(time: t1, duration: d1, progress: p1)
        let gate = PollApplyGate.sidebarNeeded(last: a, now: b)
        let diff = pollDiff(old: snap(t0, d0, p0), new: snap(t1, d1, p1)).map { $0.contains(.sidebar) } ?? false
        n += 1
        if gate != diff { fails += 1; if fails < 6 { print("FAIL t \(t0)->\(t1) d \(d0)->\(d1) p \(p0)->\(p1) gate=\(gate) diff=\(diff)") } }
    }
}}}}
// first poll: gate last == nil is true; pollDiff old == nil is all three
let first = pollDiff(old: nil, new: snap(0, 0, 0))
n += 2
if PollApplyGate.sidebarNeeded(last: nil, now: .init(time: 0, duration: 0, progress: 0)) != true { fails += 1; print("FAIL first gate") }
if first != [.sidebar, .layout, .volume] { fails += 1; print("FAIL first diff") }
print("EQUIV sidebar bucket vs PollApplyGate.sidebarNeeded: \(n) cases, \(fails) mismatches")
print(fails == 0 ? "ALL PASS" : "FAILURES")
