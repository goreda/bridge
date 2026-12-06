import Foundation
import GorAVCore
import GorAVFFmpegAdapter

// K10: audio + video adapters live simultaneously, interleaved pulls on one
// task - the macOS shell's real pattern. Both must decode to their oracles
// with clean EOS and no cross-interference.
