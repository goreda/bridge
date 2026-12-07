# 1ns-38 IN2-39-DIFF: diff review of in2-39 against in2-37 and in2-38
Lab 1ns. Bridge repo goreda/bridge, HEAD e708a5201769d3daa799e50817fbeae772d4b471. Public bridge files under returns/ only. No product text opened.

Labels: READ-ONLY = I read the file text. EXECUTED-LINUX = a command I ran on Linux (diff, grep, sha256sum, wc). NOT_RUN = not done, with prerequisite. Nothing here is MOCKED.

## Method (EXECUTED-LINUX)
- diff -u returns/in2-37/SeekLandingStateMachine.swift returns/in2-39/seek/SeekLandingStateMachine.swift
- diff -u returns/in2-38/WireFrameStep.swift returns/in2-39/wire/WireFrameStep.swift
- sha256sum -c returns/in2-39/SHA256SUMS: all 9 listed files OK.
- Line counts: seek 356 to 367 (+11); wire 166 to 184 (+18).
- "old" = in2-37 or in2-38 file, "new" = in2-39 file. Ranges are the diff hunk headers.

## File 1: SeekLandingStateMachine.swift (in2-37 to in2-39/seek), 3 hunks

| # | Hunk header | What changes | Touches |
| --- | --- | --- | --- |
| 1 | -128,9 +128,17 | adds doc comment and `public enum GatePollComparison: Equatable, Sendable { case atLeast, greaterThan }` (new 131-137), and stored property `gatePollComparison` (new 140-141) | new option only |
| 2 | -145,8 +153,10 | init gains `gatePollComparison: GatePollComparison = .atLeast` (new 156-157) and assigns it (new 159) | new option only |
| 3 | -262,7 +272,8 | frame0 gate compare `if elapsed >= gateWindowSeconds` (old 265) becomes `let gateWindowElapsed = gatePollComparison == .atLeast ? (elapsed >= gateWindowSeconds) : (elapsed > gateWindowSeconds)` then `if gateWindowElapsed` (new 275-276) | new option only (its use site) |

Unchanged (no hunk): event and state enums, landing deadline compare, tick handling, failure reasons and effects.
Count: 3 hunks, 3 touch only GatePollComparison, 0 touch anything else. Behaviour changes only when the option is .greaterThan.

## File 2: WireFrameStep.swift (in2-38 to in2-39/wire), 3 hunks

| # | Hunk header | What changes | Touches |
| --- | --- | --- | --- |
| 1 | -1,7 +1,7 | header comment line 4 gains "in2-39: CropConfig." | something else: comment only, no code |
| 2 | -22,6 +22,11 | adds computed `Input.crop` (new 25-29): get builds a CropConfig from cropMode, trackedCentre, cropAspect; set writes them back. No new stored field. | CropConfig only |
| 3 | -52,6 +57,19 | adds `struct CropConfig: Equatable` (new 60-72) with mode, trackedCentre, aspect, `static let centreCover`, `static func tracked(x:y:aspect:)` | CropConfig only |

Unchanged (no hunk): the step body. The crop switch still reads input.cropMode, cropAspect, trackedCentre (new 157-160), so the picture path is untouched.
Count: 3 hunks, 2 touch only CropConfig, 1 is a comment-only edit, 0 touch other behaviour.

## Total
6 hunks over 2 files: 5 touch only the new option or type (3 GatePollComparison, 2 CropConfig), 1 comment-only, 0 touch other code.

## Defaults check (READ-ONLY; paths under returns/)

GatePollComparison default equals earlier behaviour:
- Default is `.atLeast`: in2-39/seek/SeekLandingStateMachine.swift:157. Doc at :132-133 says it is the r3/r4 `>=`.
- The .atLeast branch text `elapsed >= gateWindowSeconds` is the old line (in2-37 :265, in2-39 :275).
- Fixtures in in2-39/seek/main.swift: default is .atLeast and phase .gating :251; default fails at elapsed == 10.0 :253; explicit .atLeast equals default :255; .atLeast at 10.001 fails :260-261; poll outcomes other than the window boundary identical under both settings :277; 3000-value sweep equals old >= for .atLeast and > for .greaterThan :279-288; landing deadline unchanged under .greaterThan :291.
- Gap: the sweep compares to a `>=` written in the test, not to the in2-37 binary. The author says the 164 earlier PASS lines equal in2-37's log; I did not re-diff the logs.

CropConfig default equals earlier behaviour:
- Earlier field defaults, in2-38/WireFrameStep.swift: cropMode .centreCover :18, trackedCentre 0.5/0.5 :20, cropAspect 16/9 :24. In in2-39 the same three fields keep these defaults (in2-39/wire/WireFrameStep.swift :18, :20, :24).
- CropConfig defaults, in2-39/wire/WireFrameStep.swift: mode .centreCover :64, trackedCentre 0.5/0.5 :65, aspect 16/9 :66.
- `Input.crop` is a view over the same three fields (:25-29), so earlier call sites and stored values are unchanged.
- Fixtures in in2-39/wire/main.swift: default config :137; `.centreCover` picture equals default picture :139-140; Config equals the three fields set one by one :144-145; switching back restores default :149-150; 30 frames Config vs three fields give same picture, stamps, hold :153-161.
- Gap: :137 compares CropConfig() with .centreCover, which are the same definition, so it does not pin 0.5/0.5 and 16/9 as numbers. The numbers are pinned only by the source lines above. They now exist twice (Input :20/:24 and CropConfig :65/:66); a later edit to one would split them. Not a defect today.

## Other (READ-ONLY)
- README claims seek 174 PASS 0 FAIL and wire 45 PASS 0 FAIL, Linux swiftc 6.0.3, author-run. My grep of PASS in the logs gives 177 and 46 lines; the logs also contain ALL PASS summary lines, so this is likely not a mismatch, but I did not reconcile it.

## Not done / not measured
- NOT_RUN: compile or run of either file (no Swift toolchain here; prerequisite Linux Swift 6.0.3 and the build lines in in2-39/README.md). The 174 and 45 PASS figures are the author's, not mine.
- NOT_RUN: Darwin, swift test.
- NOT_RUN: diff of the in2-39 TEST-LOG.txt files against the in2-37 and in2-38 logs.
- Not checked: the author's own seek/SeekLandingStateMachine.diff and wire/WireFrameStep.diff against my diff.
