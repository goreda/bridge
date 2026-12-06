// AUTHORED_R2 replacement (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 1747B/0650f2b8...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: explicit demux admission.
import Foundation
import GorAVCore

/// Explicit demux admission for the decoder-only probe. An input is either
/// admitted with a recorded reason or rejected with a recorded reason; there is
/// no implicit fallback. Mixed-media sources are rejected pre-open (Stage 3 P-14).
