// W-gdb-033 candidate PlayheadTracker, implemented against the prose pin only.
//
// Pin (packet "pinned ABI decisions", integrator 2026-11-15; PlayheadTracker.read,
// PlayheadPosition.swift @ 2112af0d60df16c5473173b664903f76ce54173e, prose-only):
//   - value = anchor + played elapsed
//   - MONOTONIC within a generation: a computed decrease is clamped to the last
//     emitted value (the only drift guard; drift cap = 0 backwards movement)
//   - duration cap wins at EOF: out > durationSeconds clamps to durationSeconds
//   - freeze while paused is exact: running == false adds no elapsed
//   - seekCommitted re-arms: generation += 1, anchor replaced; nil anchor reads
//     nil until the next firstFrame
//
// KNOWN GAP (per task): these semantics are pinned in prose, not in a source
// excerpt. This is a candidate implementation of that prose; any divergence from
// the real PlayheadPosition.swift must be reported, not guessed around.


/// Candidate value tracker with a virtual clock.
/// Monotonic-within-generation + duration cap are the only guards.
