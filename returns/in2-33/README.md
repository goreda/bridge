# in2-33 end-to-end 90-frame fixture (test support, no product use)
New whole files: Wire90Frames.swift (type family Wire90Frames) and main.swift. Inputs are the bridge copies from the already returned in2-28 (WireFrameStep and its 10 support files), in2-26 (HandInputChoice.swift), in2-27 (EyeRectResolver.swift), copied byte-for-byte, not re-returned here.
Build: swiftc -o t FaceHold.swift HandDepthStyle.swift WireStroker.swift WireCropVariants.swift WireGlyphRun.swift FaceHoldMachine.swift MeshTriangles.swift TriangleShade.swift WireFrameFill.swift WireFrameStepR3Reference.swift WireFrameStep.swift HandInputChoice.swift EyeRectResolver.swift Wire90Frames.swift main.swift && ./t
EXECUTED (Linux swiftc 6.0.3): 9 PASS, 0 FAIL, 90-line table in TEST-LOG.txt. LAB-BOARD last read 14:00 UTC, tip 353ccbba.
Done criteria: same output twice in one run: PASS. Counts (stamps + capped + removed = input) on all 90 frames: PASS. Frame lines:
FRAME 0 : F00 hold=tracking/accept buf=copy in=91 stamps=91 capped=0 removed=0 skipped=0 fill=8 eye=[wire] eyes L=200.0,100.0,40.0x20.0 R=300.0,100.0,40.0x20.0 src=shader pub=yes rej=0
FRAME 89: F89 hold=tracking/accept buf=copy in=91 stamps=91 capped=0 removed=0 skipped=0 fill=8 eye=[wire] eyes L=209.0,100.0,40.0x20.0 R=309.0,100.0,40.0x20.0 src=shader pub=yes rej=0

## Script (all values are functions of the frame number; no clock, no random)
- hand missing: 10-14, 40-44, 70-71. Hand box overlaps the face box: 20-35. Pose outlier: 20-29. Pose missing (face fail): 50-53. Low landmark confidence: 60-62.
- mesh role missing (14 edges skipped): 30-32. Mesh z missing: 45-47. Zero-length mesh edge (1 removed unstampable): 75-77. Non-finite hand joint: 80. Stamp cap 40 instead of 256: 60-69 (51 dropped per frame, 510 total).
- Hand input choice: copy buffer misses the hand on 36-39 (buf=full there), full buffer invalid size on 55, full sees no hand every 4th frame. Eye lines: right eye missing 25-27, malformed left line 66, other lines ignored.
- Columns: hold=<FaceHoldMachine mode>/<FaceHold r2 decision>, buf=<HandInputChoice>, in/stamps/capped/removed (WireGlyphRun), skipped (mesh edges), fill (triangle count), eye log, pub, rej.

## Notes and judgment calls
- The script values are mine (the packet gives categories, not numbers). They are test data, not product behaviour claims.
- Mode text prints with the Swift module prefix (t.FaceHoldMachine.Reason.x) because it uses default description. Cosmetic.
- The face hold column shows two different holders (machine mode and r2 decision) and they disagree on some frames (e.g. F30-F34 machine holding, r2 accept). That is the in2-25/28 composition as built; it is not changed here.
- NOT_RUN: Darwin, real Vision/mesh data, wiring, a real clock.
sha256s in SHA256SUMS.
