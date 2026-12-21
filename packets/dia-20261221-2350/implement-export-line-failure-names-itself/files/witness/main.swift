// The witness the SPEC calls for: five cases over the export line and the export receipt.
// Compiled with the carried TimingLedger.swift. Where the module's own enum case names differ, the lab's
// patch adapts them; the five behaviours below are the contract.
import Foundation

var failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String = "") {
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
    if !ok { failures += 1 }
}

struct Plain: Encodable { let a = 1 }
struct Throwing: Encodable {
    struct Boom: Error {}
    func encode(to encoder: Encoder) throws { throw Boom() }
}

// 1. an encodable value builds its line
switch TimingLedger.exportLine(Plain(), encoder: JSONEncoder()) {
case .line(let s): check("an_encodable_value_builds_its_line", s.hasSuffix("\n") && s.contains("\"a\""), "\(s.count)")
default: check("an_encodable_value_builds_its_line", false, "not a line")
}

// 2. a throwing value names the encode failure
switch TimingLedger.exportLine(Throwing(), encoder: JSONEncoder()) {
case .encodeFailed: check("a_throwing_value_names_the_encode_failure", true)
case .line: check("a_throwing_value_names_the_encode_failure", false, "built a line")
case .utf8Failed: check("a_throwing_value_names_the_encode_failure", false, "wrong cause")
}

// 3. a clean export sets no failure receipt
let clean = TimingLedger(clock: { 0 })
_ = clean.jsonLines()
check("a_clean_export_sets_no_failure_receipt",
      clean.lastExportLineFailed == false && clean.lastExportTruncated == false)

// 4. a budget smaller than the header is the header receipt, not a line failure
let tight = TimingLedger(clock: { 0 })
_ = tight.jsonLines(maxBytes: 16)
check("a_tight_budget_is_the_header_receipt",
      tight.lastExportHeaderFailed == true && tight.lastExportLineFailed == false && tight.lastExportTruncated == false)

// 5. a line that cannot be built is its own receipt, and it is not called a truncation
let failing = TimingLedger(clock: { 0 })
failing.append(session: 1, generation: 1, segment: .video, subsystem: .decoder, kind: .note)
failing.lineOverride = { _ in .encodeFailed }
_ = failing.jsonLines()
check("an_unbuildable_line_names_itself",
      failing.lastExportLineFailed == true && failing.lastExportTruncated == false,
      "line=\(failing.lastExportLineFailed) trunc=\(failing.lastExportTruncated)")

print("witness checks=5 failures=\(failures)")
exit(failures == 0 ? 0 : 1)
