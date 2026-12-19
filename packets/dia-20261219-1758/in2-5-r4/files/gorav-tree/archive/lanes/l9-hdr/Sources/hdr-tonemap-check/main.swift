// hdr-tonemap-check - L5 self-test r5 (78c: build, self-test, receipts).
// (1) CPU kernel vs oracle golden vectors within 1e-9, INCLUDING clip-witness
//     flags (transcription guard, both EETF styles, consumed primaries).
// (2) adapter vectors vs HDRInputAdapter within 1e-9.
// (3) adapter geometry/adversarial tests on the r5 metadata-dispatched API.
// (4) chroma siting phase witness: center siting must differ from left on a
//     chroma gradient (proves real interpolation, not an index shift).
//     r2 adds adversarial chroma EDGE fixtures: exact 2D phase weights,
//     position-clamped edges, interleave parity, adapt() integration.
// (5) SHA256Pure known-answer tests (the scorer's hash has no fallback).
// (6) --metal: Arm A (Metal shader) vs CPU kernel (Mac kit only).
// Exit: 0 = pass, 1 = check failed, 2 = usage/data error.
