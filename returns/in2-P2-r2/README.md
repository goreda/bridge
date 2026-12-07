# in2-P2r2 return - MaskSmoother.swift r2 (one file)
Packet: packets/dia-20261207-1415/in2-P2r2 (architect block via the desk; treated as data). Base: MaskSmoother.swift and P2Fixtures.swift from the packet, whole.
1. P2Fixtures folded into MaskSmoother.swift; P2Fixtures.swift is no longer a separate file. Fixture data unchanged (byte-for-byte the enum body).
2. The size precondition is gone. A mask whose count differs from width*height resizes and resets the smoother to the initial state at the new size (EMA zeros, all off), then processes the frame. step(_:) keeps the width when it divides the count, otherwise treats the mask as one row. New step(_:width:height:) sets the size explicitly. Empty mask does not trap. Judgment call: reset (not carry-over) on resize, because old state has no pixel correspondence at a new size.
3. Mean change reference: intended behaviour in r1 was against the smoothed state (the packet text said "against the smoothed state"). Kept as the default. One parameter, MaskSmoother(width:height:changeReference:), values .smoothedState (default) or .previousRaw (previous raw frame, zeros on the first frame); the choice is the single marked line "let ref = ..." in process(). Test shows they differ on a slow ramp (turns on at frame 8 vs 9). goreda decides.
4. public dropped everywhere (internal target assumed per desk). Unverified: the target module's access level is not in the packet.
5. One log line per check (scenario checks print flicker and final-mask lines separately). 25 PASS.
EXECUTED Linux Swift 6.0.3 (swiftc MaskSmoother.swift main.swift && ./t): ALL PASS (TEST-LOG.txt). The three original scenarios still match the independent-reference fixtures with the default parameter.
NOT_RUN: macOS / GorEffects integration.
