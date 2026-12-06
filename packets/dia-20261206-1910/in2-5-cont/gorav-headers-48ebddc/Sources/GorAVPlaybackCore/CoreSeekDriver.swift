import Foundation
import GorAVCore
import GorAVNativeProbeKit

/// S5 integration (R2Y core lane): the CORE-side seek driver. The core owns correlation/queue-turn
/// minting and the commit ACK; the provider (peer) owns the native boundary. Contract invariants
/// enforced here:
///  - revision advances ONLY on nativeReady (the commit ACK); refused/cancelled no-mutation
///    outcomes leave the revision untouched and resume core-gated (never provider-success-gated);
///  - PINNED HANDSHAKE: the core ADOPTS the provider-issued reservedRevision; it never holds a
///    separately reserved revision;
///  - BACKWARD keyframe request only (flags bit 0); exact/ceil targets are not expressible here;
///  - provider receipts never carry a global commit - the ACK callback is the core's only commit.
