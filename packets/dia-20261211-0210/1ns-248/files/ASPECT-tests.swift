// 1ns-248 (PROP-video-params-aspect) tests. Fragment: append to the
// GorAVPlaybackCore test target. Counting runner assumed. 6 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=6.

// S1 a 16:9 frame reports 16/9 and carries its own dimensions
check(frameAspect(frameW: 1920, frameH: 1080).map { abs($0.ratio - 16.0 / 9.0) < 1e-9 && $0.width == 1920 && $0.height == 1080 } == .success(true), "S1 16:9 carried with its dimensions")

// S2 a 4:3 frame reports 4/3
check(frameAspect(frameW: 640, frameH: 480).map { abs($0.ratio - 4.0 / 3.0) < 1e-9 } == .success(true), "S2 4:3")

// S3 a zero height is refused, never an infinity
check(frameAspect(frameW: 1920, frameH: 0) == .failure(.nonPositiveDimension(field: "frameHeight", value: 0)), "S3 zero height refused, no infinity")

// S4 a zero width is refused
check(frameAspect(frameW: 0, frameH: 1080) == .failure(.nonPositiveDimension(field: "frameWidth", value: 0)), "S4 zero width refused")

// S5 a negative height is refused with the value carried
check(frameAspect(frameW: 1920, frameH: -1080) == .failure(.nonPositiveDimension(field: "frameHeight", value: -1080)), "S5 negative height refused")

// S6 a square frame reports exactly 1.0
check(frameAspect(frameW: 1, frameH: 1).map { $0.ratio == 1.0 } == .success(true), "S6 square is exactly 1.0")
