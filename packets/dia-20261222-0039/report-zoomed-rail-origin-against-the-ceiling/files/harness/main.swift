// A transcription of the two steps the slice carries: the fov height cap (slice lines 28-33) and the window grow chain
// (slice lines 54-60). The rail rect arrives from PhotonFont.chromeRail, which is NOT in this packet, so the harness takes
// it as an input and sweeps it; the transcriptions are marked with the slice line they copy.
import Foundation

struct Rect {
    let x, y, w, h: Double
    var midY: Double { y + h / 2 }
    var maxY: Double { y + h }
}

// slice :28-33 - if fovScale > 1.0001 { let h = min(box.h * fovScale, ceiling.h); box = (x, midY - h/2, w, h) }
func scaledRail(_ rail: Rect, ceiling: Rect, fovScale: Double) -> Rect {
    var box = rail
    if fovScale > 1.0001 {
        let h = min(box.h * fovScale, ceiling.h)
        box = Rect(x: box.x, y: box.midY - h / 2, w: box.w, h: h)
    }
    return box
}

// slice :54-60 - cap = max(0, ceiling.h - win.h); growTotal = min(need, cap); down = min(growTotal, max(0, win.y - vis.y))
func windowGrow(need: Double, ceiling: Rect, window: Rect, visible: Rect) -> (down: Double, up: Double, total: Double) {
    let cap = max(0, ceiling.h - window.h)
    let growTotal = min(need, cap)
    let down = min(growTotal, max(0, window.y - visible.y))
    let up = min(growTotal - down, max(0, visible.maxY - window.maxY))
    return (down, up, down + up)
}

func overflow(_ box: Rect, _ ceiling: Rect) -> Double {
    max(0, ceiling.y - box.y) + max(0, box.maxY - ceiling.maxY)
}

func detail(_ name: String, _ ok: Bool, _ text: String) {
    print("DETAIL \(name) \(ok ? "ok" : "differs") \(text)")
}

let ceiling = Rect(x: 0, y: 0, w: 1920, h: 1080)
let railH = 200.0

// 1. the height cap binds: four times the rail height is the ceiling
let capped = scaledRail(Rect(x: 100, y: 440, w: 400, h: railH), ceiling: ceiling, fovScale: 6)
detail("cap-binding", abs(capped.h - ceiling.h) < 1e-9, "h=\(capped.h) ceiling=\(ceiling.h)")

// 2. an off-centre rail escapes by exactly its offset from the ceiling's centre
let offset = 270.0   // rail midY = 270, ceiling centre = 540
let offCentre = scaledRail(Rect(x: 100, y: offset - railH / 2, w: 400, h: railH), ceiling: ceiling, fovScale: 6)
let want = 540 - offset
detail("off-centre-rail", abs(overflow(offCentre, ceiling) - want) < 1e-9,
     "overflow=\(overflow(offCentre, ceiling)) want=\(want)")

// 3. a rail centred in the ceiling stays inside
let centred = scaledRail(Rect(x: 100, y: 540 - railH / 2, w: 400, h: railH), ceiling: ceiling, fovScale: 6)
detail("centred-rail", overflow(centred, ceiling) < 1e-9, "overflow=\(overflow(centred, ceiling))")

// 4. the sweep: every rail position across the ceiling, at the scale that makes the cap bind
var escapes = 0, configs = 0
var worst = 0.0
var y = 0.0
while y <= ceiling.h - railH {
    configs += 1
    let box = scaledRail(Rect(x: 0, y: y, w: 400, h: railH), ceiling: ceiling, fovScale: 6)
    let o = overflow(box, ceiling)
    if o > 1e-9 { escapes += 1 }
    worst = max(worst, o)
    y += 20
}
detail("sweep", escapes == configs - 1,
     "configurations=\(configs) escapes=\(escapes) worst=\(worst)")

// 5. the grow chain moves the window, not the box: the same overflow survives the largest grow the ceiling allows
let win = Rect(x: 0, y: 0, w: 1920, h: 700)
let grow = windowGrow(need: overflow(offCentre, ceiling), ceiling: ceiling, window: win, visible: ceiling)
detail("grow-chain",
     abs(grow.down) < 1e-9 && abs(grow.up - 270) < 1e-9 && abs(grow.total - 270) < 1e-9,
     "down=\(grow.down) up=\(grow.up) total=\(grow.total) need=\(overflow(offCentre, ceiling)) cap=\(ceiling.h - win.h)")

let capBinds = abs(capped.h - ceiling.h) < 1e-9
let offBy = abs(overflow(offCentre, ceiling) - want) < 1e-9
let centredInside = overflow(centred, ceiling) < 1e-9
let sweepHolds = escapes == configs - 1 && abs(worst - (ceiling.h - railH) / 2) < 1e-9
let growHolds = abs(grow.down) < 1e-9 && abs(grow.up - 270) < 1e-9
let ok = capBinds && offBy && centredInside && sweepHolds && growHolds
print("\(ok ? "PASS" : "FAIL") measures-the-sweep-counts-what-escapes configurations=\(configs) escapes=\(escapes) worst=\(worst) cap=\(capped.h)")
print("MEASURE configurations=\(configs) escapes=\(escapes) worst=\(worst)")
exit(ok ? 0 : 1)
