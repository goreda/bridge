// AUTHORED NEW (2026-10-25, v4.3, L3 formats/hardware-decode lane).
// Joint audio/video seek + fallback resume surface (blocker 5; v4.2 first
// cut, reworked under architect r5 group 4). The decoders own their native
// queues and state; this coordinator SEQUENCES the two legs under a mutual
// exclusion so concurrent joint seeks cannot interleave legs across pairs.
// Sync/clock POLICY stays with L1 - this is mechanism only.
//
// HONESTY CONTRACT (r5): a completed joint seek means both legs accepted
// the same target - it does NOT prove same PTS/phase (verifying that would
// require consuming frames, which belongs to the delivery owner L1). The
// outcome is typed accordingly, and L1 verifies phase from the first
// post-seek frames plus both decoders' seek receipts.
import Foundation
