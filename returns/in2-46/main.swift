// main.swift (in2-46): prints the 90-row table and checks.
import Foundation
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let rows = WireDrawListRun.run()
let rows2 = WireDrawListRun.run()
print("--- 90-frame draw list table ---")
for r in rows { print(r.text) }
print("--- end table ---")
let bad = rows.filter { !$0.problems.isEmpty }.map { $0.frame }
check(rows.count == 90, "90 rows print")
check(rows == rows2, "same output twice in one run (determinism)")
check(bad.isEmpty, "counts reconcile with the inputs on every frame", "mismatching frames: \(bad)")
check(rows.allSatisfy { $0.items == $0.triangles + $0.stamps }, "items = triangle items + stamp items on every frame")
check(rows.contains { $0.droppedTriangles > 0 }, "script exercises dropped triangles", "frames \(rows.filter { $0.droppedTriangles > 0 }.map { $0.frame })")
check(rows.contains { $0.fillTriangles > 0 && $0.stamps > 0 }, "frames with both triangles and stamps occur")
check(rows.allSatisfy { $0.stamps > 0 }, "every frame has stamps")
// the one test that fails if WireDrawList order changes: checksum of every frame's order signature
let golden = "58627254936f93df"   // recorded from the first run of this script on the in2-41 WireDrawList
let sum = WireDrawListRun.orderChecksum(rows)
print("order checksum \(sum)")
check(sum == golden, "WireDrawList order unchanged (checksum of all 90 frames' kind and source index sequence)", "got \(sum)")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
