// Linux harness entry point (not part of the module; the suite rides in
// PollDiff.swift). Exit code = number of failed checks.
import Foundation
let failed = PollDiffTests.run()
for name in failed { print("FAIL \(name)") }
print(failed.isEmpty ? "ALL PASS (\(16) checks)" : "FAILURES=\(failed.count)")
exit(Int32(failed.count))
