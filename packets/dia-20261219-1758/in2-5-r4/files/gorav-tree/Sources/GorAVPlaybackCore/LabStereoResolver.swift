// Lab stereo/projection resolver (G0743 / 195b-B4, lab: 1nstinct), additive
// consumer seam onto the PINNED e2 vocabulary (W-gdb-048 / Types.swift sha
// 15d90863): stereoView String? in {"mono","left","right"}, projection
// String? in {"flat","vr180","equirect"}, nil = not signaled (never invented).
// The format byte parsers (Matroska StereoMode/Projection, MP4 st3d/sv3d,
// H.264 frame-packing SEI) stay in the vendored C carrier kits/b4-stereometa
// (134-check suite); this file is the vocabulary mapping + precedence chain.
//
// PINNED PRECEDENCE (W-gdb-048 over W-gdb-014): codec SEI > container side
// data > track metadata > nil. This file implements the PIN order, which
// deliberately places container side data ABOVE track metadata; the vendored
// lab C's PROPOSED order (track > container) was pre-pin and is overridden
// here. Among known values only: an unknown code never overrides a known one
// and is preserved verbatim. Eye order is never guessed: a stereo layout
// without an explicit eye cannot become "left"/"right".
//
// Mapping to the pinned vocabulary: mono layout -> "mono"; stereo layout +
// explicit eye (left/right first) -> "left"/"right" (the eye the player
// shows first); stereo layout without explicit eye -> nil + preserved row;
// projection flat -> "flat", equirect -> "equirect"; cubemap/mesh/unknown
// have no pinned word -> nil + preserved row ("vr180" is unreachable from
// the parsed formats: no parsed signal discriminates 180 vs 360).


/// Normalized stereo layout, mirror of spmeta_layout_t (order fixed).
