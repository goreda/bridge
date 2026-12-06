import Foundation
import GorAVPlaybackCore
import GorAVCore
import GorAVNativeProbeKit

// 195b-53 (review r2) witness: lease-ownership BOOKKEEPING for retained
// decoded frames. A portable fake owner records every bookkeeping release
// the store's ACTUAL code hands it; native pixel retention/readback is NOT
// claimed here (open work behind the owner's bookkeeping). Covers the r2
// review points: caller-supplied generations (no revival), refusal verdicts
// on retain failure, pin-based access that defers the owner hook, and
// honest bookkeeping labeling. Pure Swift, no FFmpeg, no network.

