# returns/1ns-2/STALE.md
Lab 1ns. Row 1ns-2. Base: gor delivery tip ffb1ee73, files of packets/dia-20261207-1415/1ns-2 only (CameraWireframeChecks.swift, CameraPipChecks.swift, Wireframe.swift, Pose.swift, PipLayer.swift).
Label: NOT_COMPILED, NOT_RUN. Read-only static review. No code was executed and nothing was compiled. Every claim below is a reading of the five files.
Scope rule used: a symbol counts as stale when it is absent from, or has a different signature or value in, the three tip files. A symbol the tip files never declare is marked ABSENT (it may live in a file this packet does not carry).

## A. CameraWireframeChecks.swift (68 checks)

| # | Test line | Symbol | Tip file now | One-line fix (port) |
| --- | --- | --- | --- | --- |
| 1 | 395, 396 (testFirstSetupHasEveryLayerOn) | WireSwitches.initial(stored:) with 4-element arrays and 4-element expected values | Wireframe.swift:535 storeKeys has 5 keys (mesh added), :540 initial maps over storeKeys.count, so it returns 5 flags | Add a fifth element: stored [nil x5] -> [true x5]; [false,nil,true,nil,nil] -> [false,true,true,true,true] |
| 2 | 401, 402 (testATripleStoredBeforePoseStillOpensPose) | initial(stored:) with a 3-element array expecting 4 | Wireframe.swift:540 pads missing entries with true up to 5 | Expected becomes [true x5] and [false,true,false,true,true] |
| 3 | 409, 411, 413 (testLayerChoiceAndFillComeBackNextSession) | load(d).flags == 4 flags; save(flags:) with 4 flags | Wireframe.swift:548 load returns 5 flags; :559-560 save indexes flags[i] for all 5 storeKeys, so a 4-element array traps (index out of range) at i=4 | Use 5-element arrays in save and in both expectations |
| 4 | 422, 423 (testPoseChoiceComesBackNextSession) | same save/load with 4 flags | Wireframe.swift:559-560 (same trap) | save(flags: [true,true,true,false,true]), expect the same 5 |
| 5 | 442 (testShowAllOpensEveryLayer) | showAll() == 4 x true | Wireframe.swift:547 returns storeKeys.map, 5 x true | Expect [true x5] (or storeKeys.count x true) |
| 6 | 522 (testTheFaceCapHolds) | WireMulti.faces(nil, extra: nil) | Wireframe.swift:573 faces is now generic: faces<T>(_ primary: T?, extra: [T]?). With both arguments nil, T cannot be inferred (compile error) | Write WireMulti.faces(nil as CameraHelperIPC.FaceRect?, extra: nil) |
| 7 | 635, 637 (testDiskLineShape) | ThreeDDiskLine.format(freeGB:swapUsedMB:swapTotalMB:depthCacheMB:footprintMB:) | ABSENT: no ThreeDDiskLine in Wireframe.swift, Pose.swift or PipLayer.swift | Not decidable from these files. Check the file that should declare it, or move the check next to it |

Checked and not stale (symbol and signature both found, values re-derived by hand): WireGeometry unit, hand, head, headAxes, blink, face, faceCountsLine, fit, cover, viewPoint, both path overloads (radiusScale, minRadius, lines, dots all present), mesh, meshRoles, meshRolesLine, planesMesh, meshEdgeNames, delaunay, dotRadius, handJointRadius, faceDotRadius; WireShape (memberwise init, lineRoles, filtered(role:), isEmpty); WireCircle; WirePoseRole; WireWeight (rest, dotScale, maxDot, quantized, distance, proximity, reach, dotRadius(base:weight:), lineWidth, dotToLine, minDotRadiusPt); WireTint; WireSwitches.master, consumerWanted, storedChoice, fillKey, storeKeys[0]; WireSmoothing (Tracked, step, merge, holdSeconds, associateMaxDistance); WireMulti.hands, maxFaces, maxHands; WireEyeLayout.rects (eyeMargin has a default); WireGestureAuto.desired; PollApplyGate; WireRectsLine; WireRectsDelta; CameraHelperIPC.FaceLandmarks, FaceRect, HandPose, Frame memberwise argument order; HandJoint.allCases (21).
Outside the three tip files, used by the tests and not checkable here: SpineTrafficColors (also used by Wireframe.swift:65-68, so it exists; .whiteComponent and the colour members were not checked).
Comment-only drift, no failing check: line 205 text says "87 points"; the fixture has 75 points (17+12+12+8+6+14+6), still above the 100-edge bound.

## B. CameraPipChecks.swift (7 checks)

The file tests CameraPipFormat and CameraPipServer. Neither is declared in Wireframe.swift, Pose.swift or PipLayer.swift. PipLayer.swift:4 says CameraPipChecks pins CameraPipLayout; PipLayer.swift:145 only names CameraPipServer in a comment. CameraPipLayout (PipLayer.swift:6-76) has margin, width(area:), clampAspect, safeArea, clampToScreens, frame(area:corner:aspect:topInset:), nearestCorner, clamp.

| # | Test line | Symbol | Tip file now | One-line fix (port) |
| --- | --- | --- | --- | --- |
| 8 | 9-13 (testHeaderRoundTrips) | CameraPipFormat.header, .headerBytes, .parse | ABSENT from the tip files | Not decidable here. Supply the file that declares CameraPipFormat |
| 9 | 17-22 (testHeaderRejectsBadMagicAndSizes) | CameraPipFormat.header, .parse | ABSENT | same as 8 |
| 10 | 26-41 (testScaledSizeKeepsAspectNeverUpscalesAndIsEven) | CameraPipFormat.scaledSize(sourceWidth:sourceHeight:), .maxWidth | ABSENT | same as 8 |
| 11 | 45 (testFrameBytesIsBGRA) | CameraPipFormat.frameBytes(width:height:) | ABSENT | same as 8 |
| 12 | 49-54 (testWindowStartsAtTheBottomRight) | CameraPipFormat.defaultFrame(visible:aspect:) | ABSENT, and the placement now lives in CameraPipLayout.frame(area:corner:aspect:topInset:) at PipLayer.swift:41. Its width is width(area:) = min(max(160, min(480, 0.24 x area.width)), 0.4 x area.width) (PipLayer.swift:9): 345.6 for the 1440-wide area in the test, not 240 | Port to CameraPipLayout.frame(area: visible, corner: 0, aspect: 16.0/9.0). Expect width 345.6, height 194.4, maxX = visible.maxX - 16 (margin, PipLayer.swift:7), minY = visible.minY + 16 |
| 13 | 58 (testRateIsTwentyFramesASecond) | CameraPipFormat.minInterval | ABSENT | same as 8 |
| 14 | 62-85 (testServerTakesOneFrameFromALoopbackClient) | CameraPipServer(), .start() -> UInt16?, .stop(), .onFrame | ABSENT | same as 8. Also Darwin-only (sin_len, Darwin.socket); it cannot run on the Linux Swift 6.0.3 setup |

## Count
stale 14 of 75 checks
Split: 6 of 68 in CameraWireframeChecks.swift are stale against the tip files with evidence on both sides (#1-#6), 1 more is ABSENT-unresolved (#7); 7 of 7 in CameraPipChecks.swift are stale or ABSENT-unresolved (#8-#14), of which only #12 has a tip-side replacement in the five files.
Root causes: (a) the mesh layer made the layer arrays 5 long, (b) WireMulti.faces became generic, (c) the pip wire format and server are not in the tip files, and the placement moved to CameraPipLayout.

## Process note
While scoping, 1ns also ran one declaration-name grep (symbol names only, nothing copied or used) on a file in the in2 packet folder P1. No finding above relies on it. All findings use the five packet files only.
