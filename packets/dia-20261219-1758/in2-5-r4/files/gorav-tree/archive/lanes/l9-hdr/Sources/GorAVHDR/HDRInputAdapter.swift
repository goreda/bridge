// GorAVHDR L5 r5 - input adapter: decoded 10-bit planes -> transfer-encoded
// RGB signal floats. r5 (architect r4.1 delta + part-2 finding 4):
//  - the transform is DISPATCHED BY METADATA: matrix coefficients (bt601/
//    bt709/bt2020ncl), range (limited/full) and bit depth come from the
//    descriptor, never hardcoded; a mapping the adapter cannot honor is a
//    typed refusal, not wrong pixels.
//  - REAL PLANE LAYOUTS: planar3 (Y,U,V) and semiPlanar2 (Y + interleaved
//    UV, the actual p010le shape). Per-plane strides validated separately.
//  - p010 reserved low 6 bits checked in strict mode; planar10 words > 1023
//    are a container violation (rejected), NEVER mask-wrapped. The extended
//    policy relaxes the SIGNAL RANGE (codes outside 64..940 legal), not the
//    container.
//  - Chroma siting is a REAL 2D phase (r2): vertical half-row phase is
//    implemented for BOTH sitings (chroma row c centers on luma 2c+0.5);
//    horizontal left = co-sited nearest, center = linear interp. Edge
//    positions clamp the position, never the floored index. Phase witness
//    + adversarial chroma edge tests pin the exact weights.
//  - Checked preflight: aggregate byte budget computed BEFORE any copy or
//    allocation; all products overflow-checked.
