import Foundation

/// Deterministic subtitle layout over a fixed character cell.
///
/// No font measurement is performed anywhere: every grapheme cluster occupies
/// one fixed cell (`cellWidth` x `cellHeight`, default 10 x 20, supplied by
/// the caller and documented in SPEC.md) and every text line occupies one
/// cell height. Coordinates: origin at the top-left of the viewport, y grows
/// downward. Boxes are anchored inside a safe area inset by
/// `safeAreaFraction` (default 5%) on every side.
///
/// PlayRes scaling: when the most recent parse was ASS with explicit
/// PlayResX/PlayResY, cell sizes and positions scale by viewport / PlayRes,
/// so boxes are defined in PlayRes space and mapped onto the viewport.
///
/// Stacking: cues sharing one anchor stack away from the anchor edge in
/// active order (bottom anchors upward, middle/top anchors downward).
///
/// Layout metadata comes from the most recent `parse` call on this instance;
/// cue arrays that did not come from that parse are laid out bottom-center
/// with no PlayRes scaling.
