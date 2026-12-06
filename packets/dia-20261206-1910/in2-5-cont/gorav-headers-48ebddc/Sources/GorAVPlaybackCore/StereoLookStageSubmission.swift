import Foundation
import StereoLookNativeContract

// P31-STEREO-LOOK stage submission (lane: stereo/photon), part of the
// shared caller implementation on the QUALIFIED v7 transport: the
// presenter's remembered stage state around the QUALIFIED
// StereoLookStageAdapter. The adapter already owns installation epochs
// and typed stale-refusal; this wrapper owns the CALLER-side facts the
// render seam needs between frames:
//  - the CURRENT submission (latest produced payload + its exact block
//    revision), held across frames so an admitted-frame render can bind
//    the stage block without re-producing;
//  - the OUTCOME lifecycle on the submission: a .produced frame REPLACES
//    the submission, an .unchanged frame KEEPS it (same accepted state),
//    a .gated frame CLEARS it AND rebinds the installation. The pinned
//    contract (c455d945 l.632) is about BINDABILITY: while the
//    publication gate is closed the BINDING keeps the stage uninstalled
//    - no payload exists to bind and no earlier payload may be bound
//    either. The stage-installation EPOCH is intentionally NON-nil
//    during the gate: v10 (Z4C v9 T44.reproduced) the QUALIFIED source
//    RETAINS its accepted frame/host across gated frames, so clearing
//    only the wrapper's submission left the states diverged - a later
//    identical reopen answered .unchanged with no payload and the
//    wrapper stayed nil forever. The wrapper therefore pairs the clear
//    with a stage REBIND: invalidate clears the source's accepted state
//    and the fresh install mints a new epoch EAGERLY on the gated frame
//    itself (an arriving frame is never an implicit install), so the
//    next open-gate frame RE-PRODUCES under the fresh epoch and every
//    pre-gate payload stays epoch-refused forever - refused typed under
//    its own dead epoch AND under the live rebound one.
//  - the INSTALL/INVALIDATE pairing the Ops grounding pins: invalidate
//    clears the installation AND the submission (rebind / retire /
//    surface / stream / source change), and install mints a FRESH
//    stage epoch with no submission - a payload produced under an older
//    epoch can never be bound after any invalidation (the adapter's
//    typed .staleStageEpoch / .uninstalled refusals enforce it).
//  - BLOCK QUERY: block(admitted:) consumes the current submission
//    against the ADMITTED frame + installed epoch + exact revision via
//    the adapter's typed consume. Every typed refusal answers nil and
//    mutates nothing (the submission stays whole for the matching
//    frame). There is no substitution key anywhere: the full FrameKey
//    equality of the concrete presenter binding is the only identity.
//  - AUTHORITY: the host's setter calls authorityChanged() on every
//    actual host-state change or loss; the submission is cleared and
//    the stage rebound (fresh epoch), so a block can never outlive the
//    authority it was produced under.
//
// The runtime-owner publication/ack gate and the title boundary are
// untouched: nothing here publishes, acknowledges, activates, or binds
// a title source; the shadow stays diagnostic-only.
//
// INERT until Ops composes the presenter wiring; the encode-side
// consume of the returned block is Ops's separate renderer composition.

