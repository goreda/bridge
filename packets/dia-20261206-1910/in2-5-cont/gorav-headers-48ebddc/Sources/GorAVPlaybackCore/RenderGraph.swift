import Foundation
import GorAVNativeProbeKit

// R1 (arch-195b, Mac-free part): render graph stage-interface contracts and
// the per-frame uniform block. Each stage is a typed encoder that writes ONLY
// its own fields of one FrameUniforms value; the presenter upload is NOT implemented here. setHostTransform stays in gdb's lane: it is consumed here through
// the HostTransform contract, never reimplemented.

// Uses the existing HostTransform.swift type and its validation.

/// Implemented by the presenter side (gdb's lane) to publish the current
/// host transform. The graph reads it per frame; it never calls back in.
