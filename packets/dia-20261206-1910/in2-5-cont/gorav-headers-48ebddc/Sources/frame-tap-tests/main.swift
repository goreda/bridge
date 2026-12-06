import Foundation
import GorAVPlaybackCore
import GorAVNativeProbeKit

// Witness for the R5 decoded frame tap: rate limiting, bounded queue with
// evict-oldest overflow, FIFO consumption, latest readback, stale-session
// fencing, counter exactness.

