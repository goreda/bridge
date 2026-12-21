// The base witness: the carried file has no clamp at all - its whole body sits inside the AppKit guard - so the two
// added witness checks are FAIL by construction. The preservation checks are source checks and run in files/check.py.
import Foundation
print("FAIL adds-restore-fits-inside-the-visible-frame the carried file declares no clamp")
print("FAIL adds-restore-keeps-a-fitting-frame-unchanged the carried file declares no clamp")
