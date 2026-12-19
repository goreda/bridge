import Foundation
var fails = 0
func req(_ c: Bool, _ m: String) { if !c { fails += 1; print("FAIL", m) } }
func run(_ g: inout OverlayTickGate, ticks: Int, ax: Bool = true, urgent: Bool = false) -> Int {
    var n = 0; for _ in 0..<ticks where g.tick(axObserverInstalled: ax, urgent: urgent) { n += 1 }; return n
}
var g = OverlayTickGate()
// idle: full rate for the quiet window, then 1 in idleStride
req(run(&g, ticks: OverlayTickGate.quietTicksBeforeIdle) == OverlayTickGate.quietTicksBeforeIdle, "full rate in the quiet window")
req(run(&g, ticks: 400) == 100, "idle samples 1 in 4 (100 of 400)")
// the first idle tick after the window is skipped, the 4th samples
g = OverlayTickGate(); _ = run(&g, ticks: 8)
req([g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false)] == [false, false, false, true], "stride pattern")
// activity returns to full rate immediately
g = OverlayTickGate(); _ = run(&g, ticks: 50); g.noteActivity()
req(run(&g, ticks: 8) == 8, "activity -> full rate again")
req(run(&g, ticks: 400) == 100, "then idle again")
g = OverlayTickGate(); _ = run(&g, ticks: 8); _ = g.tick(axObserverInstalled: true, urgent: false); _ = g.tick(axObserverInstalled: true, urgent: false)
g.noteActivity(); _ = run(&g, ticks: 8)
req([g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false), g.tick(axObserverInstalled: true, urgent: false)] == [false, false, false, true], "activity clears the skip count")
// urgent never skips and resets idle
g = OverlayTickGate(); _ = run(&g, ticks: 50)
req(run(&g, ticks: 20, urgent: true) == 20, "urgent samples every tick")
req(run(&g, ticks: 8) == 8, "urgent resets the quiet window")
// no AX observer: never slows
g = OverlayTickGate(); req(run(&g, ticks: 500, ax: false) == 500, "no observer -> every tick")
// ~calls per second at 0.13 s ticks when idle stays under 2.1/s
let idleRate = Double(run(&g, ticks: 0)) ; _ = idleRate
g = OverlayTickGate(); _ = run(&g, ticks: 8); let perSec = Double(run(&g, ticks: 4000)) / (4000 * 0.13)
req(perSec < 2.2 && perSec > 1.8, "idle ~1.9 calls/s, was 7.7 (got \(perSec))")
print(fails == 0 ? "OK" : "FAILED \(fails)"); exit(fails == 0 ? 0 : 1)
