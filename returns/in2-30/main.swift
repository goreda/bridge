import Foundation
typealias C = WireLogCollector
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let col = C()
// ---- 100-frame run with the real modules
let hc = HandInputChoice(), fm = FaceHoldMachine()
var cs = C.State(), hs = HandInputChoice.State(), fs = FaceHoldMachine.State()
var printed: [(Int, String)] = []; var handLines = 0, faceLines = 0, eyeLines = 0, droppedTotal = 0
var heldFrames = 0
let both = ["eye=L 0 0 960 1080", "eye=R 960 0 960 1080"], onlyL = ["eye=L 0 0 960 1080"]
var state2 = cs
var printed2: [(Int, String)] = []
for k in 0..<100 {
    // hand: worker w1 sees hands on full only, from frame 0; at frame 60 copy sees hands too (no change of buffer)
    let o = HandInputChoice.Observation(worker: "w1", copy: .init(count: k >= 60 ? 1 : 0, width: 640, height: 360), full: .init(count: 2, width: 1920, height: 1080), orientation: "up", mirrored: false)
    let (d, h2) = hc.decide(o, state: hs); hs = h2
    // face: no pose for frames 20..29, hand overlap 50..52
    let bad = k >= 20 && k < 30, overlap = k >= 50 && k < 53
    let fr = FaceHoldMachine.Input(clockMs: Double(k) * 33, headPose: bad ? nil : [0, 0, 0], shape: [Double(k)], faceBox: [0, 0, 1, 1], handBox: overlap ? [0, 0, 1, 1] : nil, landmarkConfidence: 0.9)
    let f = fm.step(fr, state: fs); fs = f.state
    if f.log != nil { heldFrames += 1 }
    // eye: none until frame 40, both 40..69, only L from 70, back to both at 90
    let eyeIn: [String] = k < 40 ? [] : (k < 70 ? both : (k < 90 ? onlyL : both))
    let e = EyeRectResolver.resolve(lines: eyeIn, frameWidth: 1920, frameHeight: 1080)
    let fr1 = C.Frame(wire: [], hand: d.logs.map { ("w1", $0) }, eye: e.log, face: f.log)
    let r = col.collect(fr1, state: cs); cs = r.state; droppedTotal += r.dropped
    for l in r.lines { printed.append((k, l)); if l.hasPrefix("[hand]") { handLines += 1 }; if l.hasPrefix("[face]") { faceLines += 1 }; if l.hasPrefix("[wire] eye") { eyeLines += 1 } }
    // hostile feed: the same hand lines repeated every frame, to prove the collector dedupes by itself
    let hostile = C.Frame(wire: ["[wire] rects x"], hand: [("w1", "[hand] input=1920x1080 orient=up mirrored=false"), ("w1", "[hand] buffer=full 1920x1080 n=2")], eye: e.log, face: f.log)
    let r2 = col.collect(hostile, state: state2); state2 = r2.state
    for l in r2.lines { printed2.append((k, l)) }
}
check(handLines == 2, "100 frames: hand lines 2 in total (input once, buffer once)", "\(handLines)")
check(printed2.filter { $0.1.hasPrefix("[hand]") }.count == 2, "hostile feed repeating the hand lines every frame: still 2 hand lines")
check(faceLines == heldFrames && faceLines == 17, "face hold: one line per held frame (10 fail + 2 good-streak, 3 hand + 2 good-streak = 17)", "\(faceLines)")
check(printed.filter { $0.1.hasPrefix("[face]") }.map { $0.0 } == Array(20..<32) + Array(50..<55), "face lines come on exactly the held frames 20..31 and 50..54")
check(eyeLines == 4 && printed.filter { $0.1.hasPrefix("[wire] eye") }.map { $0.0 } == [0, 40, 70, 90], "eye line on change only: frames 0 (missing), 40 (both), 70 (left only), 90 (both)", "\(printed.filter { $0.1.hasPrefix("[wire] eye") }.map { $0.0 })")
check(printed2.filter { $0.1 == "[wire] rects x" }.count == 1, "wire line repeated 100 times prints once")
// order inside a frame
let fr0 = printed.filter { $0.0 == 0 }.map { $0.1 }
check(fr0.count == 3 && fr0[0].hasPrefix("[hand] input=") && fr0[1].hasPrefix("[hand] buffer=") && fr0[2] == "[wire] eye-rect missing", "frame 0 lines: hand input, hand buffer, eye missing", fr0.joined(separator: " / "))
let f20 = printed.filter { $0.0 == 20 }.map { $0.1 }
check(f20 == ["[face] hold reason=fail ms=0"], "frame 20: the face line alone")
let mix = col.collect(C.Frame(wire: ["[wire] a"], hand: [("w9", "[hand] input=1x1 orient=up mirrored=true"), ("w9", "[hand] buffer=copy 1x1 n=0")], eye: "[wire] eye-rect missing", face: "[face] hold reason=conf ms=5"), state: .init())
check(mix.lines == ["[wire] a", "[hand] input=1x1 orient=up mirrored=true", "[hand] buffer=copy 1x1 n=0", "[wire] eye-rect missing", "[face] hold reason=conf ms=5"], "order inside a frame: wire, hand, eye, face", mix.lines.joined(separator: " / "))
// determinism and stability
func replay() -> [String] { var s = C.State(); var all: [String] = []
    for k in 0..<100 { let f = C.Frame(wire: k % 10 == 0 ? ["[wire] r\(k / 30)"] : [], hand: [("w1", "[hand] input=1x1 orient=up mirrored=false"), ("w2", "[hand] buffer=full n=\(k / 50)")], eye: k < 50 ? "a" : "b", face: k % 7 == 0 ? "[face] hold reason=fail ms=\(k)" : nil)
        let r = col.collect(f, state: s); s = r.state; all += r.lines }; return all }
check(replay() == replay(), "same input twice gives the same lines (deterministic)", "\(replay().count) lines")
// workers independent
var ws = C.State()
let a = col.collect(C.Frame(hand: [("A", "[hand] input=1x1 orient=up mirrored=false")]), state: ws); ws = a.state
let b = col.collect(C.Frame(hand: [("B", "[hand] input=1x1 orient=up mirrored=false"), ("A", "[hand] input=1x1 orient=up mirrored=false")]), state: ws)
check(a.lines.count == 1 && b.lines == ["[hand] input=1x1 orient=up mirrored=false"] && b.dropped == 1, "input line once per worker: B prints its own, A's repeat is dropped")
// change-only for hand buffer line, then change back prints again
var hs2 = C.State(); var got: [String] = []
for l in ["[hand] buffer=copy 1x1 n=0", "[hand] buffer=copy 1x1 n=0", "[hand] buffer=full 2x2 n=1", "[hand] buffer=copy 1x1 n=0"] { let r = col.collect(C.Frame(hand: [("w", l)]), state: hs2); hs2 = r.state; got += r.lines }
check(got == ["[hand] buffer=copy 1x1 n=0", "[hand] buffer=full 2x2 n=1", "[hand] buffer=copy 1x1 n=0"], "hand buffer line: change-only, a return to an earlier value prints again")
// face never deduped
var fs2 = C.State(); var fl: [String] = []
for _ in 0..<3 { let r = col.collect(C.Frame(face: "[face] hold reason=fail ms=0"), state: fs2); fs2 = r.state; fl += r.lines }
check(fl.count == 3, "identical face lines on three frames all print")
// empty and blank
let em = col.collect(C.Frame(), state: .init()); check(em.lines.isEmpty && em.dropped == 0 && em.state == .init(), "empty frame: no lines, state unchanged")
let bl = col.collect(C.Frame(wire: ["", "  "], hand: [("w", "\t")], eye: "\n", face: " "), state: .init())
check(bl.lines.isEmpty && bl.dropped == 5 && bl.state == .init(), "blank lines dropped and counted (5), state unchanged")
check(col.collect(C.Frame(eye: nil, face: nil), state: .init()).lines.isEmpty, "nil eye and face print nothing")
// eye line: a blank does not reset the last printed
let e1 = col.collect(C.Frame(eye: "E"), state: .init()); let e2 = col.collect(C.Frame(eye: " "), state: e1.state); let e3 = col.collect(C.Frame(eye: "E"), state: e2.state)
check(e3.lines.isEmpty, "a blank eye line between two equal ones does not make the second print")
print(""); print("frame line")
for (k, l) in printed.prefix(20) { print("\(String(k).padding(toLength: 5, withPad: " ", startingAt: 0)) \(l)") }
print("... \(printed.count) lines printed in 100 frames, \(droppedTotal) dropped by the collector (real modules); hand \(handLines), face \(faceLines), eye \(eyeLines)")
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
