import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter

// (gdb chief MED r7-review) every battery line routes through here: any line
// containing "(BAD)" or ": FAIL" is counted, and the process exit code
// reflects it - a printed BAD can never again ride out on exit 0.
