// 1ns-249 (PROP-video-out-params-w + -h) tests. Fragment: append to the
// GorAVPlaybackCore test target. Counting runner assumed. 6 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=6.

// S1 the drawable size is reported unchanged
check(drawableSize(drawableW: 1280, drawableH: 720) == .success(DrawableSize(width: 1280, height: 720)), "S1 1280x720 carried")

// S2 a zero width is refused naming the drawable field, not the frame field
check(drawableSize(drawableW: 0, drawableH: 720) == .failure(.nonPositiveDimension(field: "drawableWidth", value: 0)), "S2 zero drawable width refused by its own field name")

// S3 a zero height is refused naming its own field
check(drawableSize(drawableW: 1280, drawableH: 0) == .failure(.nonPositiveDimension(field: "drawableHeight", value: 0)), "S3 zero drawable height refused by its own field name")

// S4 a negative drawable dimension is refused, not clamped
check(drawableSize(drawableW: -1280, drawableH: 720) == .failure(.nonPositiveDimension(field: "drawableWidth", value: -1280)), "S4 negative drawable width refused")

// S5 no maximum is invented for a drawable either
check(drawableSize(drawableW: 8192, drawableH: 8192) == .success(DrawableSize(width: 8192, height: 8192)), "S5 no invented maximum")

// S6 a one-pixel drawable is a drawable
check(drawableSize(drawableW: 1, drawableH: 1) == .success(DrawableSize(width: 1, height: 1)), "S6 1x1 drawable is a drawable")
