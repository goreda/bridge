// 1ns-247 (PROP-video-params-w + -h) tests. Fragment: append to the
// GorAVPlaybackCore test target. Counting runner assumed. 7 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=7.

// S1 the presented frame size is reported unchanged
check(frameSize(frameW: 1920, frameH: 1080) == .success(FrameSize(width: 1920, height: 1080)), "S1 1920x1080 carried")

// S2 a zero width is a typed refusal naming the field
check(frameSize(frameW: 0, frameH: 1080) == .failure(.nonPositiveDimension(field: "frameWidth", value: 0)), "S2 zero width refused by field name")

// S3 a zero height is a typed refusal naming its own field
check(frameSize(frameW: 1920, frameH: 0) == .failure(.nonPositiveDimension(field: "frameHeight", value: 0)), "S3 zero height refused by field name")

// S4 a negative width is refused, not clamped to zero
check(frameSize(frameW: -1920, frameH: 1080) == .failure(.nonPositiveDimension(field: "frameWidth", value: -1920)), "S4 negative width refused, not clamped")

// S5 the refusal carries the offending value unchanged
check(frameSize(frameW: 1920, frameH: -3) == .failure(.nonPositiveDimension(field: "frameHeight", value: -3)), "S5 refusal carries the value")

// S6 a one-pixel frame is still a frame
check(frameSize(frameW: 1, frameH: 1) == .success(FrameSize(width: 1, height: 1)), "S6 1x1 is a frame")

// S7 no maximum is invented: 16384 square is carried as given
check(frameSize(frameW: 16384, frameH: 16384) == .success(FrameSize(width: 16384, height: 16384)), "S7 no invented maximum")
