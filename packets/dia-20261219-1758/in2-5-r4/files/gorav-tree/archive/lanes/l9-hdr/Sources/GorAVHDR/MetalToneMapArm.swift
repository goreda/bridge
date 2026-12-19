// GorAVHDR L5 r5 - Arm A: native Metal tone-map shader (HARNESS arm).
// The MSL mirrors ToneMapKernel.swift r5 (float precision): BOTH labelled
// EETF styles (BT.2390 report + the pinned libplacebo v7.349.0 bt2390 mirror
// with knee_offset), primaries-CONSUMED luma (passed in from the plan, never
// hardcoded 2020), HLG OOTF display peak, coding reference = sdrTargetPeakNits,
// and upper+lower gamut desaturate. Completion errors are checked (a failed
// command buffer is never scored), geometry + byte budget validated before
// any allocation, threadgroup size from the pipeline's device limits, and
// this arm is explicitly the HARNESS device.
// AUTHORED_NEW 2026-10-25 r5, NOT_COMPILED / NOT_RUN on Mac yet.
