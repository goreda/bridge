// 1ns-260 (PROP-speed) tests. Fragment: append to the GorAVPlaybackCore test target.
// Counting runner assumed. 9 top-level check statements, no loop, so the run must
// print ALL_CHECKS_PASS n=9.

// S1 a plain rate reads as its value
check(playbackSpeedReading(reported: "1.0") == .success(.value(1.0)), "S1 1.0 reads as value 1.0")

// S2 a fractional rate is carried, not rounded
check(playbackSpeedReading(reported: "0.5") == .success(.value(0.5)), "S2 0.5 reads as value 0.5")

// S3 surrounding whitespace is trimmed before the parse
check(playbackSpeedReading(reported: " 2 ") == .success(.value(2.0)), "S3 padded 2 reads as value 2.0")

// S4 the absent property is .unavailable, never a zero rate
check(playbackSpeedReading(reported: nil) == .success(.unavailable), "S4 absent rate is unavailable, not 0.0")

// S5 zero is refused carrying the value it was given
check(playbackSpeedReading(reported: "0") == .failure(.nonPositive(reported: "0")), "S5 zero refused, value carried")

// S6 a negative rate is refused, not clamped to zero
check(playbackSpeedReading(reported: "-1.5") == .failure(.nonPositive(reported: "-1.5")), "S6 negative refused, not clamped")

// S7 a non-finite rate is its own refusal, not a number
check(playbackSpeedReading(reported: "nan") == .failure(.notFinite(reported: "nan")), "S7 nan refused as notFinite")

// S8 an unparsable rate carries the string as it was passed
check(playbackSpeedReading(reported: "Fast") == .failure(.notANumber(reported: "Fast")), "S8 Fast refused, value as passed")

// S9 an empty string is empty, not a number
check(playbackSpeedReading(reported: "") == .failure(.empty), "S9 empty refused as empty")
