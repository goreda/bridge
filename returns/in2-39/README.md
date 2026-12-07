# in2-39 one-parameter versions: frame0 gate poll strictness and the crop model
LAB-BOARD last read 14:30 UTC, tip 13c3804b. Two independent builds (two folders, each with its own main.swift).
Bases (packet named in2-16, 18, 21, 17; I used the latest versions that supersede them): seek/ builds on returns/in2-37 (machine without the test enum = in2-32 r4 minus tests; in2-37 is not on the bridge yet, see my in2-37 return); wire/ builds on returns/in2-38 (WireFrameStep with fillWinding, on in2-28, which carries the in2-21/in2-17 crop code). Unchanged files used byte for byte: seek/ ExactElapsed.swift, SeekTagAdapter.swift, SeekLandingTests.swift (from in2-37); wire/ the nine other files and WireFrameFill.swift from in2-38.

## seek/ : GatePollComparison
`public enum GatePollComparison { atLeast, greaterThan }`, a Config value on the machine (`gatePollComparison`, init parameter, default .atLeast). The frame0 gate poll fails with frame0Timeout when elapsed >= window (.atLeast, the earlier behaviour) or elapsed > window (.greaterThan). Nothing else in the machine changed; the landing deadline stays strict (r4).
Build: swiftc -o t ExactElapsed.swift SeekLandingStateMachine.swift SeekTagAdapter.swift SeekLandingTests.swift main.swift && ./t
EXECUTED (Linux swiftc 6.0.3): 174 PASS, 0 FAIL. The 164 earlier PASS lines are identical to the in2-37 log (diffed); 10 new: default .atLeast, default and explicit .atLeast fail at elapsed == 10.0, .greaterThan waits at 10.0 and fails at the next Double above, 9.99 waits in both, other poll outcomes identical under both settings, sweep of 3000 values equals the old >= and the new > exactly, landing deadline unchanged. The printed case table is in TEST-LOG.txt.

## wire/ : CropConfig
`WireFrameStep.CropConfig { mode, trackedCentre, aspect }` with `.centreCover` and `.tracked(x:y:aspect:)`, and `Input.crop` as a computed read/write view over the existing cropMode, trackedCentre and cropAspect fields (no second copy, earlier call sites unchanged). Default = centreCover, 0.5/0.5, 16/9.
Build: swiftc -o t FaceHold.swift HandDepthStyle.swift WireStroker.swift WireCropVariants.swift WireGlyphRun.swift FaceHoldMachine.swift MeshTriangles.swift TriangleShade.swift WireFrameFill.swift WireFrameStepR3Reference.swift WireFrameStep.swift main.swift && ./t
EXECUTED: 45 PASS, 0 FAIL. The 35 in2-38 PASS lines are identical (diffed); 10 new: default config, centreCover/tracked pair gives different pictures, Config equals the three fields set one by one, aspect travels, switching back restores the default, no crop window gives nil picture whatever the Config, 30 frames equal.

## Judgment calls
1. The packet's "one named Config" for the crop model: the step had three loose Input fields, so I added the named value over them rather than a second storage. If a stored Config was meant, it is a one-line change.
2. in2-16 PollDiff already carries both of its open choices as parameters (TorrentStoppedBucket, LayoutThreshold, defaults unchanged); the "gate poll" of this packet is the machine's frame0 gate, so PollDiff is untouched.
3. Defaults unchanged. Which setting ships is for goreda and the owner.
NOT_RUN: Darwin, swift test, wiring.
sha256s in SHA256SUMS.
