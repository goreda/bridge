// r16d candidate runner, never compiled by the author. Prints the check detail and a plain PASS or FAIL line.
import Foundation

let result = await R16dPumpBranchesCheck.run()
print(result.detail)
print(result.ok ? "R16D_PUMP_PASS" : "R16D_PUMP_FAIL")
exit(result.ok ? 0 : 1)
