import Foundation
import GorAVCore
import GorAVFFmpegAdapter

// Audio admission/fault battery (mirrors the video battery posture):
// every non-pinned-family input must be a TYPED refusal, never a decode.
// (gdb chief MED r7-review) every battery line routes through here: any line
// containing "(BAD)" or ": FAIL" is counted, and the process exit code
// reflects it - a printed BAD can never again ride out on exit 0.
