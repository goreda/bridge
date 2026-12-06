// L2 presenter (block 78d): aspect-fit viewport math. Pure Swift, no AppKit
// or Metal, so it is verifiable off-Mac against an independent oracle.
// AUTHORED NEW 2026-10-25, L2 lane.
import Foundation

/// Letterbox fit of a frame into a drawable, preserving aspect.
/// The v1.4 CGImage sink used CALayer default contentsGravity (.resize),
/// which DISTORTS aspect on any non-matching window size (the v1.4 window
/// is 640x480 while the fixture is 640x360). The Metal presenter letterboxes
/// instead; the change is deliberate and measured by the check executable.
/// Typed pixel rect (review point 6: a tuple member cannot synthesize
/// Equatable; this type can).
