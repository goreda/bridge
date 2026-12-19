// GorAVHDR L5 - float (EDR/linear) readback scorer r6 (block 78d).
// r6 (L4 r5 review 13:12): the float path now has the SAME strict binding
// as the rgba8 path - each input carries its OWN InputEnvelope (L4 v2
// draft: armID/kernelVersion/corpusRevision/fixtureSha256 + frame{
// corpusFrameIndex/observedPtsTicks/timebase/frameSha256}), the scorer
// cross-checks corpus frame identity BETWEEN the two arms, verifies each
// sidecar's frameSha256 against the ACTUAL bytes it scores, enforces units
// (referenceWhiteNits) and primaries equality between arms (comparing
// different units is a typed refusal, never a number), and decodes margins
// only inside the status+sha256 envelope (DRAFT is reported, never frozen).
// Formats are the L4 DISTINCT layouts: rgbf32 (3 x f32 LE, 12 B/px),
// rgbaf16 (4 x f16, 8 B/px; alpha dropped EXPLICITLY with a witness),
// rgbaf32 (4 x f32 LE, 16 B/px; alpha dropped explicitly). The GPU texture
// name "rgba32Float" is NOT a valid sidecar format: naming it is a typed
// refusal - export the actual byte layout instead.
// Metric: linear-parity only (maxAbs/meanAbs/p99Abs); CIEDE2000 lives in
// the rgba8 path. DRAFT margins are NOT an approved threshold.
