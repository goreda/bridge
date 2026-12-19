// r16e candidate runner, never compiled by the author. Prints the check detail and a plain PASS or FAIL line.
import Foundation
#if canImport(AppKit) && canImport(CoreAudio)
let result = await R16eMissingPtsCheck.run()
print(result.detail)
print(result.ok ? "R16E_MISSINGPTS_PASS" : "R16E_MISSINGPTS_FAIL")
exit(result.ok ? 0 : 1)
#else
print("R16E_MISSINGPTS_NOT_MAC")
exit(2)
#endif
