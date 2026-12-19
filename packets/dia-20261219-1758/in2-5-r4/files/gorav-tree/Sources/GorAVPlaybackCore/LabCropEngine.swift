// Lab crop engine (G0736 / 195b-N10, lab: 1nstinct): multi-pixfmt luma
// extraction + temporal stabilizer, additive consumer seam behind the pinned
// TapCropDetector surface. Ported line-faithful from kits/n10-cropdetect
// (cropdetect.c, C99); the C reference with its own test suite stays vendored
// in kits/n10-cropdetect and is the executable witness. The pinned
// TapCropDetector/BorderScanConfig semantics are NOT changed by this file.
// Threshold mapping into the pinned surface: barMaxLuma <-> blackThreshold,
// sampleStride <-> sampleStep; the pinned mean/peak scan stays the acceptance
// vocabulary (W-gdb-045).


/// Pixel layouts the engine can sample luma from.
