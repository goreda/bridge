// main.swift (in2-33): runs the 90-frame script twice in one process and prints the table.
import Foundation
var failures = 0
func check(_ ok: Bool, _ name: String, _ detail: String = "") {
    if ok { print("PASS \(name)" + (detail.isEmpty ? "" : " | \(detail)")) } else { failures += 1; print("FAIL \(name)" + (detail.isEmpty ? "" : " | \(detail)")) }
}
let first = Wire90Frames.run()
let second = Wire90Frames.run()
print("--- 90-frame table (run 1) ---")
for l in first { print(l.text) }
print("--- end table ---")
check(first.count == 90, "script has 90 frames")
check(first == second, "same output twice in one run (determinism)")
var badCount: [Int] = []
for (i, l) in first.enumerated() where !l.countsAddUp { badCount.append(i) }
check(badCount.isEmpty, "stamps + capped + removed = input on every frame", "bad frames: \(badCount)")
check(first.contains { $0.capped > 0 }, "script exercises the stamp cap", "capped total \(first.reduce(0) { $0 + $1.capped })")
check(first.contains { $0.removed > 0 }, "script exercises removed-unstampable", "removed total \(first.reduce(0) { $0 + $1.removed })")
check(first.contains { $0.text.contains("holding") }, "script exercises a hold state")
check(first.contains { $0.text.contains("buf=full") } && first.contains { $0.text.contains("buf=copy") }, "both buffer choices occur")
check(first.contains { $0.text.contains("pub=no") } && first.contains { $0.text.contains("pub=yes") }, "eye line published and not published both occur")
check(first.contains { $0.text.contains("skipped=0") == false }, "mesh edges skipped on the missing-role frames")
print("FRAME 0 : \(first[0].text)")
print("FRAME 89: \(first[89].text)")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
