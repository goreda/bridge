// 1ns-258 (PROP-video-format) tests. Fragment: append to the GorAVPlaybackCore test
// target. Counting runner assumed. 7 top-level check statements, no loop, so the run
// must print ALL_CHECKS_PASS n=7.

// S1 the plain layout name maps to the module's own case
check(videoPixelFormat(reported: "yuv420p") == .success(.yuv420p), "S1 yuv420p maps")

// S2 the comparison is case-insensitive, the value carried is the module's
check(videoPixelFormat(reported: "NV12") == .success(.nv12), "S2 uppercase NV12 maps")

// S3 surrounding whitespace is trimmed before the comparison
check(videoPixelFormat(reported: " bgra ") == .success(.bgra), "S3 padded bgra maps")

// S4 an empty string is refused as empty, not as unknown
check(videoPixelFormat(reported: "") == .failure(.empty), "S4 empty refused as empty")

// S5 whitespace only is empty, not unknown
check(videoPixelFormat(reported: "   ") == .failure(.empty), "S5 blank refused as empty")

// S6 a near-miss is refused, never mapped to the nearest case
check(videoPixelFormat(reported: "nv21") == .failure(.unknown(reported: "nv21")), "S6 nv21 refused, not mapped to nv12")

// S7 the refusal carries the string as it was passed, not a lowercased copy
check(videoPixelFormat(reported: "YUV422P") == .failure(.unknown(reported: "YUV422P")), "S7 refusal carries the value as passed")
