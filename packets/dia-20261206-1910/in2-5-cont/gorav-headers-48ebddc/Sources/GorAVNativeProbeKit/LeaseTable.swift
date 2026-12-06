// AUTHORED_R2 replacement (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 2912B/0f5fb9eb...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: ownership accounting.
import Foundation

/// Ownership accounting for native frame buffers, separate from the contract-level
/// FrameLeaseLedger (which tracks protocol stage transitions). LeaseTable answers
/// one question: who currently owns buffer slot N, and is every acquire matched
/// by exactly one release before teardown. A leak here is a retained native buffer;
/// it is recorded, never silently dropped.
