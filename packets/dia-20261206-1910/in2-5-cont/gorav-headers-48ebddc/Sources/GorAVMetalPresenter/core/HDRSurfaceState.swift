// L2 presenter, HDR-PRESENTER (arch-198a 5(b)/5(c), DR-198A-5C option 1):
// typed, revisioned HDR surface state and screen-metrics intake on the
// presenter side of the gor<->gorav handoff. Pure Foundation (same pattern
// as AspectFit.swift) so the file builds into the macOS target and the
// Linux witness unchanged. AUTHORED NEW 2026-11-16, lane c.
//
// Frozen seam (6 lane-c rulings, relayed via Main 2026-11-16):
// goreda/instinct lane/gdb-198a-hdr-handoff @
// 3af4a273e4c6cb1680436c58735f2153460a1b51,
// archive/gor/Sources/gor/GorAVHDRHandoff.swift.
// Module direction: gorav cannot import the gor target, so the presenter
// publishes these gorav-native types; the gor-side adapter conforms to the
// frozen HDRSurfaceStateSource/HDRScreenMetricsSink protocols and maps
// 1:1. Every mapping below names its frozen counterpart.
import Foundation

/// 1:1 mirror of SurfaceContract.OutputIntent (AppKit-gated, Linux-blind).
/// The mirror exists so this file never imports the gated contract; the
/// Darwin presenter switches on OutputIntent and passes the mirror case.
/// Mirror of the frozen seam's negotiation outcomes, NOT of its state
/// kinds - the frozen seam never sees this enum.
