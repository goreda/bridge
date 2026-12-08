// main.swift (in2-47): prints the sweep table and checks. Arguments: path of the in2-33 log, path of the in2-34 log.
import Foundation
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let a33 = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "in2-33-TEST-LOG.txt"
let a34 = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "in2-34-TEST-LOG.txt"
let rows = FaceHoldSweep.table()
let rows2 = FaceHoldSweep.table()
print("--- face hold sweep over the in2-33 90-frame script (no ranking) ---")
for r in rows { print(r.text) }
print("--- end table ---")
check(rows.count == 24, "one row for every pair: 6 priority orders x 4 leave counts")
check(rows == rows2, "reproducible: same table twice in one run")
let allSamePriority = Dictionary(grouping: rows, by: { $0.leave }).values.allSatisfy { g in g.allSatisfy { $0.text.dropFirst(24) == g[0].text.dropFirst(24) } }
check(allSamePriority, "on the in2-33 script the 6 priority orders give identical rows per leave count (the script never has two reasons at once)")
print("--- same sweep on the in2-34 scripted run (it has frames where two reasons apply), extra table ---")
var scripted: [FaceHoldSweep.Row] = []
for p in FaceHoldSweep.priorities { for l in FaceHoldSweep.leaves { scripted.append(FaceHoldSweep.row(priority: p, leave: l, inputs: FaceHoldSweep.in234Scripted())) } }
for r in scripted { print(r.text) }
print("--- end extra table ---")
check(scripted.contains { $0.byReason != scripted[0].byReason && $0.leave == 2 } || scripted.filter { $0.leave == 3 }.contains { $0.byReason != scripted.first { $0.leave == 3 }!.byReason }, "on the in2-34 scripted run the priority order changes the reason counts")
let def = rows.first { $0.priority == [.fail, .hand, .conf] && $0.leave == 3 }!
print("shipped defaults row: \(def.text)")
print("held frames of the defaults row: \(def.heldFrames)")
// the in2-33 log: frames whose line says holding
let log33 = (try? String(contentsOfFile: a33, encoding: .utf8)) ?? ""
var logHeld: [Int] = []
for l in log33.components(separatedBy: "\n") where l.hasPrefix("F") && l.contains("hold=holding") {
    if let n = Int(l.dropFirst().prefix(2)) { logHeld.append(n) }
}
check(!log33.isEmpty && logHeld == def.heldFrames, "defaults row equals the in2-33 log: same held frames", "log \(logHeld.count) frames, row \(def.framesHeld)")
// the in2-34 log: the scripted run has 56 held frames under the default config
let log34 = (try? String(contentsOfFile: a34, encoding: .utf8)) ?? ""
var logN = -1
for l in log34.components(separatedBy: "\n") where l.contains("the 90-frame equality run exercises hold") {
    if let r = l.range(of: #"\d+ held frames"#, options: .regularExpression) { logN = Int(l[r].split(separator: " ")[0]) ?? -1 }
}
let s = FaceHoldSweep.summarize(FaceHoldMachine(), priority: [.fail, .hand, .conf], leave: 3, inputs: FaceHoldSweep.in234Scripted())
print("in2-34 scripted run, defaults: held=\(s.framesHeld) longest=\(s.longestHold) starts=\(s.holdStarts) first=\(s.holdStartFrames)")
check(logN > 0 && s.framesHeld == logN, "defaults row equals the in2-34 log: held frames on the in2-34 scripted run", "row \(s.framesHeld), log \(logN)")
// the table must change when a default changes: a changed leave count changes the defaults row
check(rows.contains { $0.leave != 3 && $0.priority == [.fail, .hand, .conf] && $0.framesHeld != def.framesHeld }, "the sweep is sensitive to the leave count")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
