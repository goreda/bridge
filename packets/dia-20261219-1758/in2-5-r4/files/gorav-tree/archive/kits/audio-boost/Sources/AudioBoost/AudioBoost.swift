// Audio boost: Float32 PCM gain core (GORAV-AUDIO-BOOST row, lane
// lane/audio-boost-2026-11-19). Base pin: gorav main
// c14319061ef70a0a65caed32c78b8c84bb46922e.
//
// Scope: ONE typed gain transaction over Float32 PCM with measured
// peak/headroom, a declared ceiling, and typed invalid-input refusal.
// Policy source: lane/arch-199m-batch6/audio-boost-raise.md and
// lane/arch-199m-batch7/audio-boost-atomicity.md (candidate specs): the
// boost verb is a single typed gain operation (never the mpv-era two-IPC
// replay of volume-max + add-volume), no-clamp semantics under the strict
// policy (seed 140 with headroom 145 -> refusal, not 150), explicit limit
// refusal at the ceiling, and refusal BEFORE any mutation (atomicity).
//
// Deliberately out of scope (other rows / already merged elsewhere):
// equalizer presets / biquad filtering, channel mixing or remapping,
// resampling and sample-format conversion (LabSwrConverter seam), sink
// control flow and UI. This file never imports AVFAudio/AudioUnit; the
// Darwin adapter boundary belongs to the acceptance fixture, not here.
//
// Atomicity contract: every refusal is computed BEFORE the first write.
// A refused transaction leaves the input buffer bit-identical. The limiter
// policy writes only after the full request validates; there is no partial
// application path.
//
// Pure Swift stdlib + Foundation math only: macOS 13 deployment, Linux
// typecheck/test friendly. No font-, file- or host-specific values.
