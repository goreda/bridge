import Foundation
typealias E = EyeRectResolver
typealias R = EyeRectResolver.Rect
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
var table: [(String, Int, String)] = []
func run(_ n: String, _ lines: [String], w: Double = 1920, h: Double = 1080) -> E.Output { let o = E.resolve(lines: lines, frameWidth: w, frameHeight: h); table.append((n, o.rects.count, o.log)); return o }
let Lr = R(x: 0, y: 0, width: 960, height: 1080), Rr = R(x: 960, y: 0, width: 960, height: 1080)
let both = run("both present", ["eye=L 0 0 960 1080", "eye=R 960 0 960 1080"])
check(both.rects == [Lr, Rr] && both.published && both.log == "[wire] eyes L=0.0,0.0,960.0x1080.0 R=960.0,0.0,960.0x1080.0 src=shader", "both present: [L, R] and the eyes log", both.log)
let onlyL = run("only L", ["eye=L 12 8 900.5 1000"])
check(onlyL.rects == [R(x: 12, y: 8, width: 900.5, height: 1000)] && onlyL.log == "[wire] eye-rect missing" && !onlyL.published, "only L: the left eye only, missing line")
let onlyR = run("only R", ["eye=R 960 0 960 1080"])
check(onlyR.rects == [R(x: 0, y: 0, width: 1920, height: 1080)] && onlyR.log == "[wire] eye-rect missing" && onlyR.right == Rr, "only R: R not drawn, left eye = frame rect (PROPOSAL), missing line")
let none = run("none", [])
check(none.rects == [R(x: 0, y: 0, width: 1920, height: 1080)] && none.log == "[wire] eye-rect missing", "none: left eye only (frame rect), missing line")
let noneBad = run("none, bad frame size", [], w: 0, h: 1080)
check(noneBad.rects.isEmpty && noneBad.log == "[wire] eye-rect missing" && noneBad.rejectedLines == ["frame size not usable"], "none with an unusable frame size: no rects, missing line, reason")
check(E.resolve(lines: [], frameWidth: .nan, frameHeight: 1080).rects.isEmpty && E.resolve(lines: [], frameWidth: 1920, frameHeight: -1).rects.isEmpty, "NaN or negative frame size: no rects")
// exact equality, awkward values
let ex = run("exact values", ["eye=L 0.1 0.2 959.9999999 1079.1", "eye=R 960.3 -0.7 960.25 1079.125"])
check(ex.rects == [R(x: 0.1, y: 0.2, width: 959.9999999, height: 1079.1), R(x: 960.3, y: -0.7, width: 960.25, height: 1079.125)], "exact equality with the published numbers (no rounding, no drift), negative y allowed")
check(ex.rects[0].width.bitPattern == (959.9999999 as Double).bitPattern && ex.rects[1].x.bitPattern == (960.3 as Double).bitPattern, "bit-identical doubles")
let tabbed = run("tabs and spaces", ["eye=L\t0  0 960\t1080", "eye=R 960 0 960 1080  "])
check(tabbed.rects == [Lr, Rr], "tabs, repeated spaces and trailing spaces parse")
let sci = E.parse("eye=L 1e2 0 5e2 2.5e2"); check(sci == .rect(.L, R(x: 100, y: 0, width: 500, height: 250)), "exponent notation parses")
// malformed
for (n, line) in [("zero width", "eye=L 0 0 0 1080"), ("negative height", "eye=R 0 0 960 -5"), ("NaN", "eye=L nan 0 960 1080"), ("inf", "eye=L 0 0 inf 1080"), ("text", "eye=L a b c d"), ("too few", "eye=L 0 0 960"), ("too many", "eye=L 0 0 960 1080 7"), ("wrong eye", "eye=C 0 0 960 1080"), ("lower case", "eye=l 0 0 960 1080"), ("empty value", "eye=L"), ("no space after eye", "eye=L0 0 960 1080 1")] {
    let o = run("malformed: " + n, [line])
    check(o.rejectedLines.count == 1 && o.log == "[wire] eye-rect missing" && !o.published, "malformed (\(n)): rejected with a reason, missing line", o.rejectedLines.first ?? "")
}
// a malformed later line does not replace a good earlier one
let keep = run("bad line after good", ["eye=L 0 0 960 1080", "eye=R 960 0 960 1080", "eye=L 0 0 -1 1080", "eye=R nan 0 1 1"])
check(keep.rects == [Lr, Rr] && keep.rejectedLines.count == 2 && keep.published, "rejected later lines never replace a good earlier line, 2 reasons")
// duplicates
let dup = run("duplicate L, last wins", ["eye=L 0 0 960 1080", "eye=R 960 0 960 1080", "eye=L 5 5 100 100"])
check(dup.rects == [R(x: 5, y: 5, width: 100, height: 100), Rr], "duplicate eye lines: the last good one wins")
let dup2 = run("duplicate R, last wins", ["eye=R 1 1 1 1", "eye=R 960 0 960 1080", "eye=L 0 0 960 1080"])
check(dup2.rects == [Lr, Rr], "duplicate R: last wins, order in the list does not matter")
// other lines ignored
let other = run("other message lines", ["layout=1 instances=2", "eye=L 0 0 960 1080", "", "eye=R 960 0 960 1080", "frame 7"])
check(other.rects == [Lr, Rr] && other.rejectedLines.isEmpty, "lines without an eye token are ignored, no reason")
// direct rects
check(E.resolve(left: Lr, right: Rr, frameWidth: 1, frameHeight: 1).rects == [Lr, Rr], "published rects pass through unchanged")
let badRect = E.resolve(left: R(x: 0, y: 0, width: -1, height: 5), right: Rr, frameWidth: 1920, frameHeight: 1080)
check(badRect.rects == [R(x: 0, y: 0, width: 1920, height: 1080)] && badRect.rejectedLines == ["eye=L: rect not usable"] && badRect.log == "[wire] eye-rect missing", "published rect not usable counts as absent, with a reason")
// log rect text equals the WireRectsLine style
check(E.text(R(x: 1.25, y: -2, width: 960, height: 1080.04)) == "1.2,-2.0,960.0x1080.0", "log rect text uses %.1f like WireRectsLine", E.text(R(x: 1.25, y: -2, width: 960, height: 1080.04)))
check(both.log == E.resolve(lines: ["eye=R 960 0 960 1080", "eye=L 0 0 960 1080"], frameWidth: 1920, frameHeight: 1080).log, "line order does not change the log (L first)")
print(""); print("case                           rects log")
for (n, c, l) in table { print("\(n.padding(toLength: 30, withPad: " ", startingAt: 0)) \(c)     \(l)") }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
