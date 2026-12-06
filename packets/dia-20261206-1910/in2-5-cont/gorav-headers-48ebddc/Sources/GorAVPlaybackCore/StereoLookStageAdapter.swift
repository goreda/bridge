import Foundation
import StereoLookNativeContract

// P30-STEREO-LOOK stage adapter (lane: stereo/photon): the stage OWNER's
// installation-epoch and stale-refusal boundary around the qualified
// StereoLookStageSource. Additive on the qualified v4 composition; no
// qualified byte changes.
//
// Contract (pinned by the Ops SurfaceContract grounding; none invented):
//  - FrameKey stays generic here. The presenter binds it to the real
//    core FrameIdentity with FULL equality in the concrete presenter
//    binding file (shared surface, Ops-composed). This adapter never
//    inspects, projects or re-keys a frame: no leaseKey, no PTS tuple,
//    no selected-field comparison anywhere.
//  - STAGE-INSTALLATION EPOCH: owned HERE as an explicit counter, minted
//    only by installStage(); never inferred from session, presentation
//    or surface generation. invalidate(_:) (rebind / retire / surface /
//    stream / source change) clears the installation AND the source's
//    accepted frame state, so the next frame after invalidation is
//    never deduped against pre-invalidation state and requires a fresh
//    installStage().
//  - FRAME: a frame answered before any installation refuses typed
//    (.uninstalled); an arriving frame is NEVER an implicit install.
//  - CONSUME: the consumer supplies the ADMITTED frame, the INSTALLED
//    stage epoch and the EXACT revision. Each is compared against the
//    payload BEFORE decode; any mismatch refuses typed
//    (frame/stageEpoch/revision) and nothing mutates. A matching triple
//    defers to the payload's own consume (ABI-validated shader words
//    only, never packet memory).
//  - The runtime-owner publication/ack gate is preserved whole: this
//    adapter never publishes, acknowledges or activates; the shadow
//    stays diagnostic-only; the title boundary (.noTitleSourceBound in
//    the source lane) is unchanged.
//
// INERT until Ops composes the presenter binding; App registration is
// owned elsewhere.

/// Why an installation was torn down. Detection of the underlying
/// surface/stream/source change is the caller's (the session observes
/// those); the adapter owns only the reset semantics.
