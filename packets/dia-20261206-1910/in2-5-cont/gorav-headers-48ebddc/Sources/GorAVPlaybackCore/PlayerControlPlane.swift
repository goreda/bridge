// PlayerControlPlane (block 168 m3, L7/L8 factory gap, trunk hook L1/C1) - candidate r3.
// PURE CORE: no AppKit/Metal/CoreAudio imports - compiles and unit-tests on Linux
// (GorAVPlaybackCore target is glob-sourced; tests live in Tests/PlayerControlPlaneTests).
// The Mac session (GorAVEmbeddedSession) and any facade arbitrate through this ONE
// plane, so an illegal transition is refused typed in exactly one place.
// r3 (review finding): seek PRESERVES its origin state - a seek begun from paused
// resolves back to paused on BOTH committed and refused outcomes, never silently
// resumes playback.
import Foundation

/// Monotonic player lifecycle. rawValue order is NOT the transition order;
/// legality is defined only by PlayerControlPlane.allows.
