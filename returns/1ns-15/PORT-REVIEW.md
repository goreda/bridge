# 1ns-15 PORT-REVIEW: second reading of returns/1ns-9

Status: NOT_COMPILED. Everything below is read-only (by reading). Nothing was executed on Linux, nothing was mocked, no Swift toolchain was used. Only three tip files were used: Wireframe.swift, Pose.swift, PipLayer.swift (packets/dia-20261207-1415/1ns-15, bridge 7702976e). Files reviewed (sha256):
- returns/1ns-9/CameraWireframeChecks.swift, 669 lines, 4651b7fae0287e92f9c7f6d897a67ffb678efe47d97385bc9ab643617d5953b5
- returns/1ns-9/CameraPipLayoutChecks.swift, 20 lines, af82461fce0f6fc5541254322605fb160b613d10d3e62f5bb21086a50541419d
Claim labels: "read-only" = checked by reading the tip text. One small python check of the edge table and of two float divisions is labelled "executed (python, no Swift)".

## 1. The line-92 repair (CameraWireframeChecks.swift, testLowLandmarkConfidenceDrawsNothing)
- Before (packet 1ns-9 and 1ns-2 copy, line 92): `leftEye: [[0.3900, 0.6000], [0.3450, 0.6303], [0.2550, 0.6303], [0.2100, 0.6000], [0.2550, 0.5697], [0.3450, 0.5697]],`
  This is a stray fixtureFace() eye row. It ends with a comma, has no rightEye and no closing parenthesis, so the FaceLandmarks( call on line 91 never closes. It did not compile. (The same text sits in the 1ns-2 copy, so it was in the input, not made by the port.)
- After (line 92): `leftEye: eye, rightEye: eye)`
- Right? Yes (read-only). It closes the call. It uses the local `eye` declared on line 90, which was otherwise unused. FaceLandmarks (Pose.swift:504) has memberwise labels box, yaw?, pitch?, roll?, confidence, landmarksConfidence, faceCount, leftEye?, rightEye?...; the call gives box, confidence, landmarksConfidence, faceCount, leftEye, rightEye in declaration order, yaw/pitch/roll defaulted: valid. The expected nil follows from Wireframe.swift:173 (`landmarksConfidence >= 0.4`; the test uses 0.2), which returns nil before any eye is read.
- Caveat: the old 6-point row is a plausible different intent, but any eye value gives the same nil here.

## 2. Non-compiling lines (by reading): count 0 after the repair (1 before it: line 92)
Checked: all memberwise inits (FaceLandmarks lines 75, 91-92, 170-180, 303, 328, 341; FaceRect 520; HandPose 527; Frame 528-530 in declaration order with exposureChanging after visionMS; WireShape; WireCircle; Tracked; SidebarKey), the five-flag arrays (WireSwitches.storeKeys has 5 keys, Wireframe.swift:535), `faces<T>` with `nil as CameraHelperIPC.FaceRect?` (line 522), the tuple results of load/master, both path overloads (CGRect vs [CGRect]), and the nested mirror() helper (Int(Substring)! is valid).
Risks, not errors (count 2, unverified, for the Mac compile):
- line 221: one closure with six || and one && over hasPrefix/== tests. Valid Swift; the type checker could be slow, and a split into two lets is a safe fallback.
- line 151: `SpineTrafficColors.poseGrey.whiteComponent` needs SpineTrafficColors (not in the three files) and a grey-compatible colour at run time, or NSColor raises. Not checkable here.

## 3. Expected values that do not follow from tip code: count 0
Every assertion in the 669-line file whose type is in the three files was followed by hand (read-only). Worked values that match: hand 21 circles / 6 lines, gap 20 / 6; head box (0.2,0.7) and (0.6,0.5); axes end y 0.5-0.24; blink 7 points, pupil (0.4,0.6); fit/cover cases; viewPoint 20/80/45; path bbox 0..200 x 0..100; roles [0,1,2,3] and [0,1,2,3,0]; planes roles 42 (7+8+3+8+2+8+6); real-lip frame (OU/OD and IU0/ID0 order, CL.x < CR.x); face circles 44 and line counts [17,7,6,15]; weight 0.2 gives scale 1.0, quantized 10/48; smoothing 0.45, 0.19/0.81, hold 0.4 s (0.2 held, 0.5 gone), noise stays near 0.0033 < 0.005; eye rects; consumerWanted, gesture, poll gate, rects line; delaunay 3/5/8 edges and <=3 collinear; rects delta 0.5 rule.
Executed (python, no Swift): the meshEdgeNames table has 69 edges, no mirror asymmetry, no upper-lower lip tie, no nose-to-mouth tie; 160/(16/9) is exactly 90.0, so `fit(...) == same` holds.
Pip file (CameraPipLayoutChecks.swift, read-only): width 345.6, height 194.4, maxX = 1440 - 16, minY = 25 + 16 = 41, margin 16, contained in the area: all follow from PipLayer.swift:9, 33-52 and clamp.
Not checkable: testDiskLineShape (ThreeDDiskLine is not in the three files; left as written, as the port says).

## 4. Stale lines missed: count 1 (comment text only, no failing assertion)
- line 234: message says "87 points triangulated, not the 69-edge table". The fixture face has 75 points (17+6+6+6+6+8+6+14+6; no pupils, no medianLine). 69 is right. The assertion (> 100 lines) still holds. Suggested text: "75 points triangulated".
Looked at and not stale: master() tests (lines 428-438) use 4-element arrays; master() is length-agnostic so they pass. Optional change to 5 elements, no value changes.

## 5. Counts
- diff of the port against the packet copy: 10 hunks (line 92; 7 five-flag hunks at 395-396, 401-402, 409, 411, 413, 422-423, 442; line 522; 2 comment lines added at 633-634). All read-only agreed.
- non-compiling lines after repair: 0 (2 risks listed)
- expected values not following from tip code: 0
- stale lines missed: 1 (comment)
- NOT_COMPILED. goreda's Mac compile is still the gate.
