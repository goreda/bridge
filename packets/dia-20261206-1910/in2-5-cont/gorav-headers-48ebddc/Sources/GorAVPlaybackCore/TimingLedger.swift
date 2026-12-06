// L1 REWORK v2 (architect PART1/PART2 verdict 2026-10-25, REVISION):
// bounded timing/lifecycle observability ("TimingLedger").
// Rework deltas against v1:
//  (finding 1/5) RTTransitionBuffer is REMOVED. The render callback posts
//    to SPSCEventRing (GorAVCAtomics-backed, preallocated, true SPSC with
//    acquire/release publication and a sticky overflow latch). An off-RT
//    fold stamps drained events with their POST-TIME clock reading, not
//    the drain time (finding 4).
//  (finding 5) QueueBoundEvidence.admissionBoundHolds now requires
//    overrun==0, recorded push count>0, maxAvail<=watermark+maxChunk, and
//    watermark+maxChunk<=capacity. The predicate lives HERE, in production
//    code - never asserted from tests.
//  (finding 8) Export is JSONEncoder-based (no manual interpolation), with
//    a versioned fixed header line, finite-value sanitization, bounded
//    notes (256 UTF-8 bytes) and a byte-bounded export with an explicit
//    truncation marker line. Non-finite clock readings refuse success.
//  (finding 3) OnceOnlyRelease is REMOVED: the sink lifecycle is a
//    per-generation state machine in the sink itself (re-armable across
//    start/stop cycles). GenerationFence is now atomic (GoravCAtomics).
import Foundation

