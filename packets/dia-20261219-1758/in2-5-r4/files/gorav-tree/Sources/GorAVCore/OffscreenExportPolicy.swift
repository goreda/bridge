// Packages/gorav/Sources/GorAVCore/OffscreenExportPolicy.swift
// Pure (Metal-free) offscreen/export policy values and default resolution, 2026-11-26.
// Deliberately free of Metal/AppKit imports so the Linux synthetic harness compiles it and the
// differential tests pin every default SELECTION to the pre-export inline choice. Scope limit (ruling):
// these tests prove WHICH target/directive/geometry a nil argument selects; they do NOT prove unchanged
// render pixels - that equivalence is Mac-gate evidence.


/// The offscreen render-target format selection: a call site that names no format resolves to
/// .fromSurfaceContract - the pre-export selection. .rgba16Unorm is requestable ONLY by the qualified
/// export call.
