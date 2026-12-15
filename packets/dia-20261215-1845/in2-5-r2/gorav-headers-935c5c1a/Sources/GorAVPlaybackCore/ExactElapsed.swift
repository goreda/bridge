// ExactElapsed.swift (in2-32). Pure, Foundation only. An elapsed time as an integer
// (seconds, attoseconds) pair, so a strict deadline compare needs no Double. Same shape as
// Swift's Duration.components for a non-negative duration.
// Valid: seconds >= 0 and 0 <= attoseconds < 1_000_000_000_000_000_000. Anything else is
// refused (nil): negative durations, a non-normalised pair, and for a Double input a negative,
// non-finite or too-large (>= 2^63 s) value.
