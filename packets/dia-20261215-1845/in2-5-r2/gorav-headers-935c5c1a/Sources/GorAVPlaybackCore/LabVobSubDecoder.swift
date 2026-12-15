// Lab VobSub decoder (G0742 / 195b-B2, lab: 1nstinct), additive consumer
// seam: line-faithful Swift port of kits/b2-vobsub/vobsub.c (IDX
// timing/palette/placement parsing, MPEG-PS SPU extraction, SPU RLE decode,
// control sequences, forced/clear, seek reset). The C carrier with its
// 57-check suite stays vendored in kits/b2-vobsub as the executable witness.
// The bitmap ABI the lab marked PROPOSED/BLOCKED_INPUT is answered by value
// types here: each decoded event is an owned LabVobSubBitmap.
// Same bounded limits, same per-event warning flags, same recovery rules.



