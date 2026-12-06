// L1 rework v4 (architect PART1 + v2-review + full-review):
// true single-producer/single-consumer rings on C11 atomics.
//  v4-1: atomic CELLS are C-owned AND C-typed: gorav_acell_create()
//        (malloc + atomic_init + compile-time lock-free assertion +
//        runtime atomic_is_lock_free proof, NULL = typed refusal). No
//        Swift allocator, no Swift-typed storage under an atomic access.
//  v4-2: BOTH rings use raw allocated storage (no Array, no CoW, no
//        subscript, no lock, no alloc on either hot path).
//  v4-3: a STICKY drop latch (droppedAnything) is set by ANY drop -
//        frame drop, partial-tail refusal, or event-ring overflow. A
//        per-generation reset clears it; "==1" exact-count reads are gone.
//  v4-4: event payloads are UNIT-TYPED (frames vs bytes); no frames value
//        is ever stored in a bytes field.
//  v4-5: render takes UInt32 frames (the AudioUnit unit); all byte
//        arithmetic is range-checked before conversion.
import Foundation
import GorAVCAtomics

/// Atomic UInt64 on a C-owned, C-typed cell (v4-1). The cell is created
/// by C (malloc + atomic_init + lock-free proof) and destroyed by C.
/// Failable: a NULL cell is a typed refusal, never a silent fallback.
