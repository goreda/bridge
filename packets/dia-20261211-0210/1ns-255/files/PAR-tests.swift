// 1ns-255 (PROP-video-params-par) tests. Fragment: append to the
// GorAVPlaybackCore test target. Counting runner assumed. 7 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=7.

// S1 par 1.0 is square
check(pixelAspect(1.0) == .success(PixelAspect(par: 1.0)), "S1 par 1.0 carried")

// S2 a half-width par is carried unchanged and is not square
check(pixelAspect(0.5).map(\.isSquare) == .success(false), "S2 par 0.5 is not square")

// S3 a doubled par is carried unchanged, not inverted
check(pixelAspect(2.0) == .success(PixelAspect(par: 2.0)), "S3 par 2.0 carried, not inverted")

// S4 a zero par is refused by name and carries the value
check(pixelAspect(0) == .failure(.nonPositivePar(value: 0)), "S4 zero par refused")

// S5 a negative par is refused, not clamped to 1.0
check(pixelAspect(-1.5) == .failure(.nonPositivePar(value: -1.5)), "S5 negative par refused, not clamped")

// S6 a NaN par is refused as non-finite, not compared and dropped
check(pixelAspect(.nan) == .failure(.nonFinitePar(value: .nan)), "S6 NaN par refused as non-finite")

// S7 an infinite par is refused as non-finite
check(pixelAspect(.infinity) == .failure(.nonFinitePar(value: .infinity)), "S7 infinite par refused as non-finite")
