// 1ns-259 (LAUNCH-sub-scale) tests. Fragment: append to the GorAVSubtitles test
// target. Counting runner assumed. 10 top-level check statements, no loop, so the run
// must print ALL_CHECKS_PASS n=10.

// S1 the flag absent starts at the module's own default scale, and says so
check(launchSubScale(configured: nil) == .success(LaunchSubScaleReading(scale: SubtitleTypography.defaultScale, source: .flagAbsent)), "S1 absent flag is the module default")

// S2 a plain value is accepted as configured
check(launchSubScale(configured: "1.5") == .success(LaunchSubScaleReading(scale: 1.5, source: .configured)), "S2 1.5 accepted as configured")

// S3 surrounding whitespace is trimmed before the parse
check(launchSubScale(configured: " 0.75 ") == .success(LaunchSubScaleReading(scale: 0.75, source: .configured)), "S3 padded 0.75 accepted")

// S4 an empty string is refused as empty, not defaulted
check(launchSubScale(configured: "") == .failure(.emptyValue), "S4 empty refused as empty")

// S5 whitespace only is empty, not a number
check(launchSubScale(configured: "   ") == .failure(.emptyValue), "S5 blank refused as empty")

// S6 a non-number is refused and carries the string as it was passed
check(launchSubScale(configured: "abc") == .failure(.notANumber("abc")), "S6 abc refused as not a number")

// S7 the upper bound is inclusive: 1e1 is exactly maxScale and is accepted
check(launchSubScale(configured: "1e1") == .success(LaunchSubScaleReading(scale: 10.0, source: .configured)), "S7 maxScale accepted at the bound")

// S8 above the bound is refused with the parsed value, never clamped to 10
check(launchSubScale(configured: "11") == .failure(.outOfRange(11.0)), "S8 11 refused, not clamped")

// S9 below the bound is refused with the parsed value, never clamped to 0.1
check(launchSubScale(configured: "0.05") == .failure(.outOfRange(0.05)), "S9 0.05 refused, not clamped")

// S10 a value that parses but is not finite is its own case, not an out-of-range one
check(launchSubScale(configured: "nan") == .failure(.nonFinite), "S10 nan refused as non-finite")
