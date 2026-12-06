// AUTHORED_R2 replacement (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 4650B/e7024d2b...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: packet feed.
import Foundation

/// Bounded packet feed between the demux read loop and the decoder. The feed is
/// explicit: every packet is admitted under a budget or the feed saturates and the
/// reader suspends (saturation is a state, not a failure - Stage 3 P-09). EOF is a
/// distinct marker, never a nil-as-error.
