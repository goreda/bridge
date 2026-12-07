# in2-42 final composed step (LAB-BOARD last read 14:59 UTC, bridge tip e708a520)
Composition (whole files, byte copies of the named rows): WireFrameStep.swift = in2-39/wire (has fillWinding and CropConfig); WireFrameFill.swift = in2-38 (= in2-39/wire); FaceHoldMachine.swift = in2-34 (r2). Unchanged from in2-33: main.swift, Wire90Frames, EyeRectResolver, HandInputChoice, FaceHold, WireCropVariants, HandDepthStyle, MeshTriangles, TriangleShade, WireGlyphRun, WireStroker (same sha256 as in2-33/in2-39). Defaults unchanged: fillWinding .sorted, CropConfig centreCover 0.5/0.5 16:9.
Changed versus in2-33 (the three returned files): WireFrameStep (adds fillWinding, CropConfig), WireFrameFill (winding parameter), FaceHoldMachine (r2).
EXECUTED (Linux swiftc 6.0.3): `swiftc -o t *.swift` on the 16 files (the 3 above plus the 13 unchanged), 0 errors, exit 0.
- 90-frame script: test.log has 9 PASS, ALL PASS. `diff in2-33/test.log test.log` = 0 differing lines (diff.txt is empty). The table (90 rows) equals the in2-33 table.
- Earlier checks of each piece against these same files: in2-34 main 59 PASS, in2-38 main 35 PASS, in2-39/wire main 45 PASS (earlier-checks-*.log), all 0 FAIL. in2-26 and in2-27 piece checks: NOT re-run here (prerequisite: their test mains and files; not part of the composed 16 files).
NOT_RUN: Darwin, drawing.
