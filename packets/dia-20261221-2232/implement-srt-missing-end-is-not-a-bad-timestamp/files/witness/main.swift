import Foundation
var checks = 0, failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String = "") {
    checks += 1
    if !ok { failures += 1 }
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
}
func outcome(_ line: String) -> String {
    do { let (s, e) = try SRTParser.parseTiming(line, line: 2); return "ok \(s) \(e)" }
    catch let e as SRTParser.ParseError { return "\(e)" }
    catch { return "other \(error)" }
}
let missing = outcome("00:00:01,000 --> ")
let malformed = outcome("00:00:01,000 --> 00:00:02,00")
let tail = outcome("00:00:01,000 --> 00:00:02,000 X1:1 X2:2")
let order = outcome("00:00:02,000 --> 00:00:01,000")
print("LINE missing=\(missing)")
print("LINE malformed=\(malformed)")
print("LINE tail=\(tail)")
print("LINE order=\(order)")
check("adds-missing-end-names-the-line", missing.contains("badTimingLine"), missing)
check("keeps-malformed-end-still-a-bad-timestamp", malformed.contains("badTimestamp"), malformed)
check("keeps-coordinate-tail-still-parses", tail.hasPrefix("ok 1.0 2.0"), tail)
check("keeps-end-before-start-still-refused", order.contains("endNotAfterStart"), order)
print("witness checks=\(checks) failures=\(failures)")
exit(failures == 0 ? 0 : 1)
