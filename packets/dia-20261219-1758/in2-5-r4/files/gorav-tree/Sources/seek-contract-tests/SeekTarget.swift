// SeekTarget.swift (in2-54, backlog G-014: CMD-seek relative forms). Pure, Foundation only.
// Resolves a relative seek (current position plus a signed delta, seconds) to an
// absolute target, clamped to the playable range.
//
// Rule: target = current + delta, then clamped to [0, duration].
//   - duration nil (unknown): clamp at 0 only, no upper bound.
//   - Any of current, delta (and duration when given) not finite: return current unchanged.
//   - current + delta overflows to a non-finite sum: return current unchanged (lab's call, see README).
//   - current already past duration: the result is duration, even for delta 0.
//   - duration < 0 (not a real duration): the range is empty; the result is 0 (lab's call, see README).
// Units are seconds (Double), as in the rest of the seek code.
