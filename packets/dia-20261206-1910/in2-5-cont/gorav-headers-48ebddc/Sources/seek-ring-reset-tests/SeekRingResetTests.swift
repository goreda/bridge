// M4 seek ring-reset PROTOCOL test (Linux): exercises the exact quiescence +
// in-place reset protocol the Mac sink performs (design C) against the REAL
// PlaybackCore primitives (GenerationFence + SPSCPCMRing + reader thread
// standing in for the RT render callback). No AudioUnit on Linux: the reader
// thread + join is the quiescence witness here; on Mac it is
// AudioOutputUnitStop's no-callback-after-return guarantee. Invariants:
//   1. No pre-reset bytes are readable post-reset (residual drained by reset).
//   2. Stale generation is fenced (checkRT false, fenced count advances).
//   3. New generation resumes immediately with correct bytes.
//   4. resetForNewGeneration is safe repeatedly (no slot/state exhaustion).
//   5. Ring counters reflect the retired generation via snapshotReceipt.
import GorAVPlaybackCore
import Foundation

