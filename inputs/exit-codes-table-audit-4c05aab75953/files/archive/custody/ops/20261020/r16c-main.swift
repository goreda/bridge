// r16c candidate runner, never compiled by the author. Prints the check detail and a plain PASS or FAIL line.
import Foundation

let result = await R16bDuplicatePtsCheck.run()
print(result.detail)
print(result.ok ? "R16B_DUPPTS_PASS" : "R16B_DUPPTS_FAIL")
exit(result.ok ? 0 : 1)
