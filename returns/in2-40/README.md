# in2-40 one-target build of the integrated in2 product files
LAB-BOARD last read 14:34 UTC, tip 13c3804b. Order and supersessions from returns/DESK-DECISIONS-20261207-1745.md ("in2-34, in2-23, in2-31, in2-21, in2-25, in2-28, in2-22, in2-30, in2-26, in2-27, in2-37 then in2-32, in2-18, in2-19, in2-20"). in2-20 is Python/sh, no Swift. No test mains, no reference copies, no test enum.

## Result: it builds as one module (18 files, product/)
EXECUTED (Linux swiftc 6.0.3): `swiftc -parse-as-library -emit-module -module-name In2Product product/*.swift` exit 0, no output; also `-parse-as-library -c -wmo`: exit 0, 0 warnings. FILE-LIST.md has each file's sha256 and source row. 17 files are byte-identical to the bridge copies; SeekLandingStateMachine.swift is the in2-37 version (in2-32 r4 without the test enum), taken from my in2-37 return because in2-37 is not on the bridge yet.
Which row each shared file comes from (all copies of the same name are byte-identical across rows unless listed below): FaceHold, HandDepthStyle, MeshTriangles, WireGlyphRun, WireStroker, WireCropVariants, TriangleShade, HandInputChoice, EyeRectResolver, SeekTagAdapter.

## Same file name, different bytes: the files to leave out (one per name)
- FaceHoldMachine.swift: use in2-34 (79df2cef...). Leave out the in2-25, in2-28 and in2-30 copies (04a990dc...).
- WireFrameStep.swift: use in2-28. Leave out in2-21 and in2-25.
- SeekLandingStateMachine.swift: use the in2-37 file. Leave out in2-18 (a34dc6ee...). The in2-32 file also builds (build-D.txt, exit 0) but still carries the test enum with 3 print calls.
## Type-name collisions (EXECUTED: all rows' product files plus the superseded ones, collisions-all-files.txt)
If the superseded files are added next to the product set (this test used: in2-18 machine, in2-32 machine, in2-21 and in2-25 WireFrameStep, in2-25 FaceHoldMachine, in2-18 adapter, and the reference copies) the build fails with invalid redeclaration of: WireFrameStep (in2-21, in2-25, in2-28 files), SeekLegPhase, SeekLegEvent, SeekLegEffect, SeekLandingStateMachine, Frame0Poll (the machine files of in2-18, in2-32 and in2-37), SeekTagAdapter (in2-18 and in2-32 adapter), SeekLandingTests (in2-18 and in2-32 machine), FaceHoldMachine (in2-25/28/30 copy against in2-34). No other collisions; the reference-copy types (WireFrameStepR2, WireFrameStepR3, FaceHoldMachineR1) do not collide. With the leave-out list above there are none. All error lines: collisions-all-files.txt.
## Judgment calls and NOT_RUN
1. Leave-out choices follow the desk's supersession notes (in2-34 supersedes the machine; in2-28 differs from in2-25 only by the fill; r4 supersedes the in2-18 machine). in2-38 and in2-39 return changed WireFrameStep.swift and the machine; they are not in this set since they are not integrated.
2. The module builds; nothing here runs the code (the tests are in each row's main.swift, which goreda's test target holds).
NOT_RUN: Darwin build, Xcode target, linking, swift test, the gor delivery tip ffb1ee73 (not read), any file outside returns/in2-*.
sha256s in SHA256SUMS.
