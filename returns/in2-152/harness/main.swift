// in2-152 harness: WireLogCollector (in2-30, verbatim) driven the way the patched
// HeadTracker.publishWireframe drives it (wire candidates from the 5s faceCounts and
// change-only meshRoles sentries, face candidate on reason change / leaving frame;
// hand empty = named gap on the tree; eye nil = produced on the layout path).
// Linux double of the site logic; the patched publishWireframe body itself is macOS-only (NOT_RUN here).
import Foundation

var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }

// Distilled copy of the patched site's per-frame pass (same order of operations).
struct Site {
    var state = WireLogCollector.State()
    var lastMesh = ""
    var lastCountsAt = -10.0
    var lastHoldKey = ""
    let collector = WireLogCollector()
    // One landmark-carrying frame. now in seconds; faces/mesh/hold mirror the sentry outputs.
    mutating func frame(now: Double, faces: String, mesh: String, holdKey: String, holdLog: String?, holdLeft: Bool) -> [String] {
        var wire: [String] = []
        var face: String? = nil
        if now - lastCountsAt > 5 { lastCountsAt = now; wire.append(faces) }
        if holdKey != lastHoldKey || holdLeft, let l = holdLog { face = l }
        lastHoldKey = holdKey
        if mesh != lastMesh { lastMesh = mesh; wire.append(mesh) }
        let out = collector.collect(WireLogCollector.Frame(wire: wire, hand: [], eye: nil, face: face), state: state)
        state = out.state
        return out.lines
    }
}

var s = Site()
// frame 1: counts due, mesh first seen, hold tracking (no face line)
let f1 = s.frame(now: 0.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=true", holdKey: "track", holdLog: nil, holdLeft: false)
check(f1 == ["[wire] faces=1", "[wire] mesh roles ok=true"], "frame 1: both wire lines, wire order kept (counts then mesh)")
// frame 2: within 5s, same mesh, tracking: nothing
check(s.frame(now: 2.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=true", holdKey: "track", holdLog: nil, holdLeft: false).isEmpty, "frame 2: quiet frame prints nothing")
// frame 3: hold starts (reason change) + same wire candidates: face line only, after any wire lines
let f3 = s.frame(now: 3.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=true", holdKey: "hold fail", holdLog: "[face] hold reason=fail ms=120", holdLeft: false)
check(f3 == ["[face] hold reason=fail ms=120"], "frame 3: face line on reason change")
// frame 4: counts due again and the hold reason changes: wire first, face printed EVERY time given (never deduped)
let f4 = s.frame(now: 6.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=true", holdKey: "hold hand", holdLog: "[face] hold reason=hand ms=120", holdLeft: false)
check(f4 == ["[wire] faces=1", "[face] hold reason=hand ms=120"], "frame 4: in-frame order wire before face; face never deduped")
// frame 5: same wire line as the last printed wire line is dropped by the collector even if a sentry refires
let f5 = s.frame(now: 12.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=true", holdKey: "hold fail", holdLog: nil, holdLeft: false)
check(f5.isEmpty, "frame 5: collector drops a wire line identical to the last printed one")
// frame 6: mesh change prints again
let f6 = s.frame(now: 13.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=false missing=outerLips", holdKey: "hold fail", holdLog: nil, holdLeft: false)
check(f6 == ["[wire] mesh roles ok=false missing=outerLips"], "frame 6: changed mesh line prints")
// leaving frame prints its face line even with the same key
let f7 = s.frame(now: 14.0, faces: "[wire] faces=1", mesh: "[wire] mesh roles ok=false missing=outerLips", holdKey: "hold fail", holdLog: "[face] hold reason=fail ms=130 left", holdLeft: true)
check(f7 == ["[face] hold reason=fail ms=130 left"], "frame 7: leaving frame prints the face line")

// hand lane (INVENTED worker feed - the real hand worker is a named gap on the bridge tree):
// the collector's hand rules still hold for when the worker lands.
var st = WireLogCollector.State()
let c = WireLogCollector()
let h1 = c.collect(WireLogCollector.Frame(wire: [], hand: [(worker: "hand", line: "[hand] input=camera"), (worker: "hand", line: "[hand] mode=pinch")], eye: nil, face: nil), state: st)
check(h1.lines == ["[hand] input=camera", "[hand] mode=pinch"], "hand lane: input line + first mode line print")
let h2 = c.collect(WireLogCollector.Frame(wire: [], hand: [(worker: "hand", line: "[hand] input=camera"), (worker: "hand", line: "[hand] mode=pinch")], eye: nil, face: nil), state: h1.state)
check(h2.lines.isEmpty, "hand lane: input once per worker ever, mode on change only")
// cross-kind order with all four slots filled (eye slot exercised via the collector API directly)
let h3 = c.collect(WireLogCollector.Frame(wire: ["[wire] a"], hand: [(worker: "h2", line: "[hand] m=x")], eye: "[eye] rects L", face: "[face] f"), state: st)
check(h3.lines == ["[wire] a", "[hand] m=x", "[eye] rects L", "[face] f"], "in-frame order is wire, hand, eye, face")

print("TOTAL \(n) fails \(fails)")
print(fails == 0 ? "ALL PASS" : "FAILURES")
