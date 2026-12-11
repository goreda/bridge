// 1ns-254 (PROP-video-params-rotate) tests. Fragment: append to the
// GorAVPlaybackCore test target. Counting runner assumed. 7 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=7.

// S1 zero degrees is a rotation and changes no axis
check(frameRotation(0) == .success(FrameRotation(degrees: 0)), "S1 zero degrees is a rotation with no axes change")

// S2 a quarter turn rotates the axes
check(frameRotation(90).map(\.rotatesAxes) == .success(true), "S2 90 rotates the axes")

// S3 a half turn keeps the axes
check(frameRotation(180).map(\.rotatesAxes) == .success(false), "S3 180 keeps the axes")

// S4 three quarter turns are carried as 270, not folded to -90
check(frameRotation(270) == .success(FrameRotation(degrees: 270)), "S4 270 carried")

// S5 a value that is not a quarter turn is refused and carries the value
check(frameRotation(45) == .failure(.notAQuarterTurn(value: 45)), "S5 45 refused carrying the value")

// S6 a negative quarter turn normalizes into 0..<360 rather than being refused
check(frameRotation(-90) == .success(FrameRotation(degrees: 270)), "S6 -90 normalizes to 270")

// S7 the drawn extent swaps its axes at a quarter turn and keeps them at a half turn
check(rotatedExtent(width: 1920, height: 1080, by: FrameRotation(degrees: 90)) == RotatedExtent(width: 1080, height: 1920)
      && rotatedExtent(width: 1920, height: 1080, by: FrameRotation(degrees: 180)) == RotatedExtent(width: 1920, height: 1080),
      "S7 extent swaps at 90 and holds at 180")
