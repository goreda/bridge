import Foundation

var count = 0
func check(_ value: @autoclosure () -> Bool, _ name: String) {
    guard value() else { fputs("FAIL \(name)\n", stderr); exit(1) }
    count += 1
}
let area = GorAVHostRect(x: -1440, y: 30, width: 1440, height: 870)
let landscape = GorAVHostFit.frame(videoWidth: 1920, videoHeight: 1080, usable: area)!
check(landscape.width == 705 && landscape.height == 396, "landscape Lua formula")
check(landscape.x >= area.x && landscape.y >= area.y, "negative-origin screen")
let portrait = GorAVHostFit.frame(videoWidth: 1080, videoHeight: 1920, usable: area)!
check(portrait.height == 783 && portrait.width == 440, "portrait Lua formula")
check(GorAVHostFit.frame(videoWidth: .nan, videoHeight: 1, usable: area) == nil, "reject NaN dimensions")
check(GorAVHostFit.frame(videoWidth: 1, videoHeight: .infinity, usable: area) == nil, "reject inf dimensions")
check(GorAVHostFit.frame(videoWidth: 0, videoHeight: 1, usable: area) == nil, "reject zero dimensions")
let huge = GorAVHostFit.frame(videoWidth: 8000, videoHeight: 8000, usable: area, chromeWidth: 0, chromeTop: 28)!
check(huge.width <= area.width && huge.height <= area.height, "contain oversized plus chrome")
check(huge.y >= area.y && huge.y + huge.height <= area.y + area.height, "frame stays in usable bounds")

var m = GorAVHostMotion()
m.tick(now: 0)
let from = GorAVHostRect(x: 0, y: 0, width: 400, height: 200)
let to = GorAVHostRect(x: 100, y: 100, width: 600, height: 500)
m.animateFrame(from: from, to: to)
var last = 400.0
for i in 1...120 {
    m.tick(now: Double(i) / 60)
    check(m.frame!.width >= last && m.frame!.width <= 600, "spring monotonic \(i)")
    last = m.frame!.width
}
check(!m.frameMoving && m.frame == to, "spring settles exact")
m.animateFrame(from: to, to: from)
m.tick(now: 2.01)
let before = m.frame!
m.animateFrame(from: before, to: GorAVHostRect(x: 300, y: 300, width: 700, height: 600))
check(m.frame == before, "retarget keeps current position")
for i in 1...180 { m.tick(now: 2.01 + Double(i) / 60) }
check(m.frame!.width == 700, "reversal settles")
m.cancelFrame()
check(m.frame == nil && !m.frameMoving, "drag cancels frame")

m.adopt(GorAVHostTransform(panX: 0, panY: 0, zoom: -0.7))
m.setPiP(true)
check(m.transform.zoom == 0, "PiP clamps suspended negative zoom")
m.nudge(dz: -1)
for i in 1...120 { m.tick(now: 6 + Double(i) / 60) }
check(m.transform.zoom == 0, "PiP nudge cannot shrink")
m.setPiP(false)
check(m.transform.zoom == -0.7, "PiP exit restores mode-local zoom")
m.setPiP(true); m.newPlayback(); m.setPiP(false)
check(m.transform.zoom == 0, "new file clears old suspended zoom")
m.adopt(GorAVHostTransform())
for _ in 0..<100 { m.nudge(dx: 1) }
for i in 1...120 { m.tick(now: 9 + Double(i) / 60) }
check(abs(m.transform.panX - 0.075) < 1e-12, "nudge lead capped, no repeat backlog")
m.reset()
for i in 1...120 { m.tick(now: 12 + Double(i) / 60) }
check(m.transform == GorAVHostTransform(), "reset settles")

m.hold(dx: 1, dy: 0, dz: 1, now: 14)
for i in 1...30 { m.tick(now: 14 + Double(i) / 60) }
check(m.transform.panX > 0.2 && m.transform.zoom > 0.3, "held keys move smoothly")
for i in 31...120 { m.tick(now: 14 + Double(i) / 60) }
let watchdog = m.transform
for i in 121...180 { m.tick(now: 14 + Double(i) / 60) }
check(m.transform == watchdog && !m.busy, "lost keyup watchdog stops")
m.hold(dx: -1, dy: -1, dz: -1, now: 17)
for i in 1...20 { m.tick(now: 17 + Double(i) / 60) }
m.releaseHold()
for i in 21...100 { m.tick(now: 17 + Double(i) / 60) }
check(!m.busy, "key release eases to zero")
let saved = m.transform
m.tick(now: .nan); m.tick(now: .infinity); m.tick(now: -100)
check(m.transform == saved, "invalid/backwards tick ignored")
m.adopt(GorAVHostTransform(panX: .nan, panY: 0, zoom: 0))
check(m.transform == saved, "external NaN rejected")
m.adopt(GorAVHostTransform())
for i in 0...600 {
    let now = 20 + Double(i) / 60
    m.hold(dx: 1, dy: -1, dz: 1, now: now); m.tick(now: now)
}
check(m.transform == GorAVHostTransform(panX: 1.5, panY: -1.5, zoom: 4), "hold clamps")
m.releaseHold(immediate: true); m.reset()
for i in 1...180 { m.tick(now: 30 + Double(i) / 60) }
check(m.transform == GorAVHostTransform(), "reset cancels old hold")
print("PASS \(count) host motion/fit checks; AppKit/native NOT_RUN")
