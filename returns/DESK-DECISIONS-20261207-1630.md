# Desk decisions, in2 returns H-0809..H-0815, 2026-12-07 ~16:30 (decision only; goreda integrates)
Mirror: returns/in2-18..24 from the in2 entries (lab page https://files.instinct.com/61t1m6ev9ko5-in2tinct-bridge). Each bundle sha256 matches the entry; every .swift/.sh/.py file sha256 matches the entry list. Secret scan clean (matches were the words token/password in test names and a sample path). The desk did not run Swift (none installed); in2-20 python and sh tests were run by the desk: ALL PASS.

Integration order for goreda: 1 in2-24, 2 in2-23, 3 in2-21, 4 in2-22, 5 in2-18, 6 in2-19, 7 in2-20.

| Row | Decision | What goreda must pick or check |
| --- | --- | --- |
| in2-24 FaceHoldMachine (A1, WL-34) | INTEGRATE | Compile on Mac. Priority fail>hand>conf is a proposal. Leave after exactly 3 good frames, conf < 0.4 strict, overlap 0.20 from FaceHold. |
| in2-23 WireGlyphRun (A1, WL-8) | INTEGRATE | Compile on Mac. maxStamps 256, axis 100...900, lineWidth 0.01 are proposals. Mesh/hand groups in fixtures are synthetic. |
| in2-21 WireFrameStep r2 | INTEGRATE | cropMode default centreCover; tracked centre is the in2-17 definition, not the shader's crop-fit. No window gives picture nil. |
| in2-22 TriangleShade | INTEGRATE | z direction, winding, back-facing 0 vs double-sided, fallback 0.0, nil-z first: all author proposals. |
| in2-18 SeekTagAdapter r2 | INTEGRATE | Double cannot separate 10 s + 1 attosecond; machine untouched; frame0 gate poll still fails at >= (open item). |
| in2-19 GorAVLogLines r2 | INTEGRATE | Placeholder default "none" vs "-" and basename of "/" ("" vs "/") parked with the M1a owner points. |
| in2-20 layer-check.sh | INTEGRATE | Report-only, exit 0 unless inputs missing or crash. Not run on the real Package.swift. |

None of these is accepted by the lab claim; Darwin compile and the real run stay with goreda.
