// Lab PGS decoder (G0741 / 195b-B1, lab: 1nstinct), additive consumer seam:
// line-faithful Swift port of kits/b1-pgs/pgs.c (Blu-ray "PG" segment-stream
// decoder + bitmap compositor). The C carrier with its 45-check suite stays
// vendored in kits/b1-pgs as the executable witness. Events are VALUE types
// (the C's PROPOSED decoder-owned-pointer ABI becomes owned arrays - the
// ownership question the lab flagged BLOCKED_INPUT is answered by value
// semantics). Same bounded limits, same drop-and-resync error behavior.
// Cropping flag and fragmented ODS sequences stay explicitly unsupported,
// exactly as the lab pinned them.

