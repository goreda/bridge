# 1ns-44 DEFAULTS-CHECK

EXECUTED (read-only: sed on clone of goreda/bridge at fdea81ec, files under returns/in2-43/product, rows from returns/in2-45/test.log). No Swift build or test run. No held files opened.

secret scan: clean

## Verdicts

1. **stamp cap** = 256 (`WireGlyphRun.swift:26`, WireGlyphRun.swift:26) : OK. Line 26: `var maxStamps: Int = 256`.
2. **axis min** = 100.0 (`WireGlyphRun.swift:28`, WireGlyphRun.swift:28) : OK. Line 28: `var axisMin: Double = 100`.
3. **axis max** = 900.0 (`WireGlyphRun.swift:29`, WireGlyphRun.swift:29) : OK. Line 29: `var axisMax: Double = 900`.
4. **line width** = 0.01 (`WireGlyphRun.swift:31`, WireGlyphRun.swift:31) : OK. Line 31: `var defaultLineWidth: Double = 0.01`.
5. **mesh weight** = 0.5 (`WireFrameStep.swift:36`, WireFrameStep.swift:36) : OK. Line 36: `var meshWeight: Double = 0.5`.
6. **fill winding** = sorted (`WireFrameStep.swift:45`, WireFrameStep.swift:45) : OK. Line 45: `var fillWinding: WireFrameFill.Winding = .sorted`.
7. **crop mode** = centreCover (`WireFrameStep.swift:64`, WireFrameStep.swift:64) : OK. Line 64: `var mode: CropMode = .centreCover`.
8. **crop tracked centre** = 0.5,0.5 (`WireFrameStep.swift:65`, WireFrameStep.swift:65) : OK. Line 65: `var trackedCentre: TrackedCentre = TrackedCentre(x: 0.5, y: 0.5)`.
9. **crop aspect** = 1.7777777777777777 (`WireFrameStep.CropConfig.aspect`, WireFrameStep.swift:66) : OK. Line 66: `var aspect: Double = 16.0 / 9.0`.
10. **missing z value** = 1.0 (`TriangleShade.swift:43`, TriangleShade.swift:43) : OK. Line 43: `init(light: Vector = Vector(x: 0, y: 0, z: 1), missingZValue: Double = 1.0, fallbackValue: Double = 0.0, minArea: Double = 1e-12) {`. Declaration is an init parameter default; matches.
11. **face confidence threshold** = 0.4 (`FaceHoldMachine.swift:32`, FaceHoldMachine.swift:32) : OK. Line 32: `var confThreshold: Double = 0.4        // from the packet`.
12. **face overlap threshold** = 0.2 (`FaceHoldMachine.swift:36`, FaceHoldMachine.swift:36) : OK. Line 36: `var overlapThreshold: Double = FaceHold().overlapThreshold   // 0.20, the in2-7 PROPOSAL`. Value 0.20 comes from FaceHold().overlapThreshold, default `overlapThreshold: Double = 0.20` at FaceHold.swift:31; matches.
13. **leave count (good frames)** = 3 (`FaceHoldMachine.swift:33`, FaceHoldMachine.swift:33) : OK. Line 33: `var goodFramesToLeave: Int = 3         // from the packet (values below 1 act as 1)`.
14. **priority** = fail,hand,conf (`FaceHoldMachine.swift:35`, FaceHoldMachine.swift:35) : OK. Line 35: `var priority: [Reason] = [.fail, .hand, .conf]`.
15. **max hold frames** = 10 (`FaceHold.swift:31`, FaceHold.swift:31) : OK. Line 31: `init(maxHoldFrames: Int = 10, overlapThreshold: Double = 0.20) {`.
16. **gate poll comparison** = atLeast (`SeekLandingStateMachine.swift:157`, SeekLandingStateMachine.swift:157) : OK. Line 157: `gatePollComparison: GatePollComparison = .atLeast) {`.
17. **gate window seconds** = 10.0 (`SeekLandingStateMachine.swift:156`, SeekLandingStateMachine.swift:156) : OK. Line 156: `public init(gateWindowSeconds: Double = 10.0, parkedVideo: Bool = false,`.
18. **hand joint confidence threshold** = 0.3 (`HandDepthStyle.swift:62`, HandDepthStyle.swift:62) : OK. Line 62: `static let confidenceThreshold: Double = 0.3`.
19. **hand full-size switch** = true (`HandInputChoice.swift:55`, HandInputChoice.swift:55) : OK. Line 55: `init(fullSizeSwitch: Bool = true) { self.fullSizeSwitch = fullSizeSwitch }`.
20. **hand first buffer** = copy (`HandInputChoice.swift:40`, HandInputChoice.swift:40) : OK. Line 40: `var current: Buffer = .copy`.
21. **hand tie, both see hands, from copy** = copy (`HandInputChoice.swift:79`, HandInputChoice.swift:79) : OK. Line 79: `else if c.count > 0 && f.count > 0 { reason = "both buffers see hands: keep \(w.current.rawValue)" }`. Behaviour: this branch sets only reason and leaves choice = w.current (line 71 `var choice = w.current`), so the buffer is kept; value matches.
22. **hand tie, both see hands, from full** = full (`HandInputChoice.swift:79`, HandInputChoice.swift:79) : OK. Line 79: `else if c.count > 0 && f.count > 0 { reason = "both buffers see hands: keep \(w.current.rawValue)" }`. Behaviour: this branch sets only reason and leaves choice = w.current (line 71 `var choice = w.current`), so the buffer is kept; value matches.
23. **hand tie, neither sees a hand, from copy** = copy (`HandInputChoice.swift:80`, HandInputChoice.swift:80) : OK. Line 80: `else { reason = "neither buffer sees a hand: keep \(w.current.rawValue)" }`. Behaviour: this branch sets only reason and leaves choice = w.current (line 71 `var choice = w.current`), so the buffer is kept; value matches.
24. **hand tie, neither sees a hand, from full** = full (`HandInputChoice.swift:80`, HandInputChoice.swift:80) : OK. Line 80: `else { reason = "neither buffer sees a hand: keep \(w.current.rawValue)" }`. Behaviour: this branch sets only reason and leaves choice = w.current (line 71 `var choice = w.current`), so the buffer is kept; value matches.

## Count
24 rows, 24 checked, 24 correct (line holds the declaration, value matches), 0 wrong.

## Wrong rows
none

Minor: table lists gate poll comparison (157) before gate window (156); each line is correct.
