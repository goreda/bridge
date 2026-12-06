// Linux harness entry point (not part of the module).
import Foundation
let failed = P2Checks.run()
for name in failed { print("FAIL \(name)") }
print(failed.isEmpty ? "ALL PASS" : "FAILURES=\(failed.count)")
exit(Int32(failed.count))
