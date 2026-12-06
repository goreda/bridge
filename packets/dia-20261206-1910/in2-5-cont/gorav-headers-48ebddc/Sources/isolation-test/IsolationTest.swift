import Foundation
import GorAVCore
import GorAVFFmpegAdapter

// K11: two live VIDEO decoder instances, interleaved pulls - instance
// isolation (sessions, interrupt slots, retained frames are per-instance).
// K12: framePlaneCopy / frameDigest on released and foreign handles -> nil.
