# 1ns-29 PARKED-POINTS: points the authors left to goreda

Lab: 1ns. Row 1ns-29 (packets/dia-20261207-1415/1ns-29/TASK.md). Bridge HEAD read: 353ccbba3c9a7422b93b030c20f5d7ade13004e5.
Inputs read (READ-ONLY): returns/DESK-DECISIONS-20261207-1500, 1530, 1600, 1625, 1630, 1700 (.md); returns/1ns-17/M1A-REVIEW.md; returns/in2-18..28/README.md. For code defaults also read the public .swift files in returns/in2-18..28, returns/1ns-12/M1A-PATCH.diff, returns/1ns-23/M1B-WIRING.md, returns/in2-P3/PollDiff.swift.
Labels: READ-ONLY = read from the files above. EXECUTED on Linux = none in this row (no code was compiled or run by 1ns). MOCKED = none. Test results quoted from in2 READMEs are in2's claims, not mine.
No ranking, no recommendation. Order is by module, then source order.
"Default now in code" gives file:line in the bridge clone under returns/. "none on bridge" = the file holding the default is not on the bridge, or the point is plan-only text.
"Alternatives" are only those the author named.

| # | Point | Module | Default now in code | Alternatives named by the author | Source |
| --- | --- | --- | --- | --- | --- |
| 1 | Open line: print basename or not, and add a `path=` key | M1a open line (1ns-12 patch, in2-19) | patch prints `[gorav] open path=<basename>`: 1ns-12/M1A-PATCH.diff (the `+` line with `[gorav] open path=`). in2-19 `openLine(path:)` prints `[gorav] open <basename>`: in2-19/GorAVLogLines.swift:34 | plain `[gorav] open` with nothing else; something else | 1ns-17 owner list 1; DESK 1600 (1ns-12) |
| 2 | Open line for remote or prepared opens (the `open(url:)` twin, about line 884) | M1a | not covered by the patch (no code) | add the twin, or leave uncovered | 1ns-17 owner list 2 |
| 3 | Nil-reason placeholder: `-` or `none` | M1a decode line (1ns-12 patch, in2-19) | patch `-`: 1ns-12/M1A-PATCH.diff (decode lines, two sites). in2-19 default `"none"`: in2-19/GorAVLogLines.swift:58 (parameter `placeholder`) | `-`; `none`; empty string allowed as given | 1ns-17 owner list 3; DESK 1600, 1630; in2-19 README 1 |
| 4 | Decode line shape: keep `reason=` key or print the bare token | M1a | both patch and in2-19 print `reason=`: in2-19/GorAVLogLines.swift:59 | bare reason token as in the plan text | 1ns-17 owner list 4 |
| 5 | Present line: print ` ms` unit word or only the number | M1a present line | patch prints `%.2f` then ` ms`: 1ns-12/M1A-PATCH.diff (`present p95=` line) | number only | 1ns-17 owner list 5 |
| 6 | Definition of "present" time | M1a present line | patch uses (commitEnd - encodeEnd) * 1000 (1ns-12/README.md, lab assumption) | presentIssued to commitEnd; t0 to commitEnd | 1ns-17 owner list 6 |
| 7 | Percentile rule: nearest-rank or floor index | M1a (patch) and in2-15 | patch: `min(n-1, Int(Double(n)*0.95))` in 1ns-12/M1A-PATCH.diff (`present p95=` line). in2-15 is nearest-rank ceil(0.95n)-1, file not on bridge | one rule for both: nearest-rank, or floor index | 1ns-17 owner list 7 |
| 8 | Present line in non-probe builds | M1a | line is inside `#if GORAV_D8_PROBES`, no define in the snapshot Package.swift (1ns-12/M1A-PATCH.diff, `#if GORAV_D8_PROBES` hunk) | accept probe-only; define the flag in the build; add an always-on timestamp series at MetalPresenter.swift:361 | 1ns-17 owner list 8; DESK 1600, 1625 |
| 9 | Decode line: first frame only or also on a later fallback | M1a | first pulled frame only, one private Bool (1ns-12/M1A-PATCH.diff, two pull sites) | also log a later VT fallback | 1ns-17 owner list 9 |
| 10 | Use in2-15/in2-19 formatters instead of inline strings | M1a | inline `print` strings in the patch | use the formatters (author says this settles points 3, 4, 5, 7 together) | 1ns-17 owner list 11 |
| 11 | `/` and `///` basename: `""` or `/` | in2-19 basename | returns `""`: in2-19/GorAVLogLines.swift:44-50 | POSIX basename gives `/` (change one line) | in2-19 README judgment call; DESK 1630 |
| 12 | Rebase and compile of the M1a patch | M1a | patch made on source_commit 07091c9c, not main 48ebddc; not compiled (no code line) | recheck context lines on 48ebddc; Mac compile | 1ns-17 owner list 10 |
| 13 | M1b R5: audio-track re-anchor (row 15) in or out | M1b wiring (1ns-10, 1ns-13, 1ns-23) | plan only; 1ns-23/M1B-WIRING.md:134-151 holds the hunk if IN | IN (hunk given at line 151); OUT (lab recommendation) | DESK 1530 (1ns-10), 1600 (1ns-13); 1ns-23 open items |
| 14 | Source for `Frame0Poll.submitted`, `nilSubmitIDs`, `stalePulls` | M1b | hunk sets all three to 0: 1ns-23/M1B-WIRING.md:99, caveat at line 188 | find a presenter-side source (author names none yet) | DESK 1600; 1ns-23 open items |
| 15 | Closure isolation for `seekMachine` access | M1b | not compiled, unverified (no code line) | none named; compile check | DESK 1600; 1ns-23 open items |
| 16 | `videoCommitted` and `videoRefused` feeds are not in the owner list | M1b | without them the machine stays in `.seeking` (1ns-23/M1B-WIRING.md:235); in2-18 adds the adapter `videoFeed` | add the two feeds (observer only) or leave | DESK 1600; 1ns-23 open items |
| 17 | `elapsed` whole seconds vs sub-second for strict 10.0 | M1b / in2-18 | wiring uses whole seconds: 1ns-23/M1B-WIRING.md:102 and note at line 112. in2-18 `elapsedSeconds(seconds:attoseconds:)`: in2-18/SeekTagAdapter.swift:119-120 | use components with attoseconds (in2-18 helper) | DESK 1600; in2-18 README |
| 18 | Integer compare (seconds, attoseconds) in the machine vs Double | in2-18 SeekTagAdapter | machine takes a Double, untouched; a Double at 10 s cannot separate 10 s + 1 attosecond | integer compare in the machine (not done) | in2-18 README limits |
| 19 | Frame0 gate poll fails at `>=` (not unified with landing `>`) | in2-1 r3, in2-18 machine | `>=` at in2-18/SeekLandingStateMachine.swift:223; landing uses `>` at line 282 | unify (direction not named) | DESK 1530 (in2-1 r3), 1630 (in2-18); REACH |
| 20 | PollDiff: does `torrentStopped` join the bucket | in2-16 / P3 PollDiff | `torrentStopped` compared in the diff rule: in2-P3/PollDiff.swift:53 (r2 file in2-16 not on bridge) | in or out of the bucket | DESK 1500 (1ns-1 P3), 1600 (in2-16) |
| 21 | PollDiff: `>=` vs `>` | in2-16 / P3 | in2-16 file not on bridge: none on bridge | `>=`; `>` | DESK 1500, 1600 |
| 22 | MaskSmoother `changeReference` | in2-P2 r2 | files not on bridge: none on bridge | smoothedState (default per the desk text); previousRaw. Also check the target is internal (public dropped unverified) | DESK 1530 |
| 23 | Crop mode for the wire overlay: centre-cover or tracked | in2-11, in2-17, in2-21 | `cropMode = .centreCover`: in2-21/WireFrameStep.swift:18 | tracked (in2-17 definition); decided by the next owner 3D log | DESK 1500, 1600, 1625; in2-21 README |
| 24 | Tracked centre meaning and default | in2-21 | `trackedCentre` 0.5/0.5 in picture units: in2-21/WireFrameStep.swift:20; the in2-17 definition, not the shader's crop-fit `target_x/y` (unknown); goreda maps shader target_x/y into the tracked centre | map shader target_x/y | in2-21 README; DESK 1600 |
| 25 | No crop window gives `picture` nil | in2-21 | nil without a window | a default rect | in2-21 README judgment call 1; DESK 1625 |
| 26 | `cropAspect` default 16/9 | in2-21 | in2-21/WireFrameStep.swift:24 | not named (listed in the new fields) | in2-21 README |
| 27 | Joint z source for hand depth | in2-8 HandDepthStyle | none: no visible effect until the product supplies joint z | owner question, no alternatives named | DESK 1500 |
| 28 | WireFrameStep `wireWeight` drives only the font axis, range 100...900 | in2-12 / in2-21 | `axisMin 100`, `axisMax 900`: in2-21/WireFrameStep.swift:53-54 (proposal 100...900) | none named; the caller wiring is goreda's | DESK 1530; in2-23 README |
| 29 | `maxStamps` cap | in2-23 WireGlyphRun | 256: in2-23/WireGlyphRun.swift:26 | none named (mesh 69 + hand 22 = 91 today) | DESK 1630; in2-23 README |
| 30 | Glyph axis range | in2-23 | 100...900: in2-23/WireGlyphRun.swift:28-29 | none named | DESK 1630; in2-23 README |
| 31 | `defaultLineWidth` | in2-23 | 0.01: in2-23/WireGlyphRun.swift:31 | none named | DESK 1630; in2-23 README |
| 32 | `lineWidth` as an optional per-line field | in2-23 | `lineWidth: Double? = nil` (nil uses config default): in2-23/WireGlyphRun.swift:21 | none named (packet's line list has none) | in2-23 README judgment call |
| 33 | Non-finite weight removes the line (counted) rather than defaulting | in2-23 | removal, counted in `removedUnstampable` | default the weight | in2-23 README judgment call |
| 34 | Cap drop order: lowest weight first, ties drop the later line | in2-23 | as stated (code in WireGlyphRun.swift, rule in header lines 11-12) | none named | in2-23 README |
| 35 | Mesh role groupings in fixtures (letters of the first role) | in2-23 | synthetic, fixtures only | product role names | in2-23 README; DESK 1630 |
| 36 | Face hold reason priority fail > hand > conf | in2-24 FaceHoldMachine | priority in `verdict`: in2-24/FaceHoldMachine.swift:65-70 | none named (author's reasoning given) | DESK 1630; in2-24 README |
| 37 | Leave hold after exactly 3 good frames | in2-24 | `goodFramesToLeave = 3`: in2-24/FaceHoldMachine.swift:28 (from the packet) | none named | DESK 1630 |
| 38 | Confidence threshold, strict `< 0.4` | in2-24 | `confThreshold = 0.4`: in2-24/FaceHoldMachine.swift:27; 0.4 itself is good | none named | DESK 1630; in2-24 README |
| 39 | Overlap threshold 0.20 of the face area | in2-24 / in2-7 FaceHold | `overlapThreshold` default from FaceHold: in2-24/FaceHoldMachine.swift:29; in2-24/FaceHold.swift:31 | none named | DESK 1630 |
| 40 | Machine judgment calls: NaN confidence counts as conf; non-finite pose or box counts as fail; malformed hand box counts as no hand; reason changes on a bad frame during a hold; hold start does not move; log on every held frame; `ms` rounded, 0 for bad clock | in2-24 | as stated in in2-24/FaceHoldMachine.swift header lines 3-19 | none named | in2-24 README judgment calls |
| 41 | Merge of the machine hold and the in2-7 FaceHold decision | in2-25 WireFrameStep r3 | kept as two separate outputs (`Output.faceHold` and old `hold`) | merge them (goreda's call) | in2-25 README |
| 42 | `meshWeight` | in2-25 | 0.5: in2-25/WireFrameStep.swift:31 | none named (PROPOSAL) | in2-25 README |
| 43 | Mesh positions come from the caller; `Output.state` is now `var` | in2-25 | as stated | none named | in2-25 README judgment calls |
| 44 | Triangle z direction (+z toward viewer, larger z nearer) | in2-22 TriangleShade | in2-22/TriangleShade.swift:8-11, drawOrder at line 69 | none named | DESK 1625 and 1630; in2-22 README |
| 45 | Triangle winding (normal = (p1-p0) x (p2-p0)) | in2-22 | in2-22/TriangleShade.swift (normal in `shade`, lines 51-62) | none named | in2-22 README |
| 46 | Back-facing brightness: 0 or lit double-sided | in2-22 | 0.0 for normal z < 0, edge-on counts as front: in2-22/TriangleShade.swift:11 | double-sided lit | in2-22 README |
| 47 | Fallback brightness for degenerate, non-finite, bad light | in2-22 | `fallbackValue = 0.0`, `minArea = 1e-12`: in2-22/TriangleShade.swift:43 | none named (parameters) | in2-22 README |
| 48 | Missing-z brightness constant | in2-22 | `missingZValue = 1.0`: in2-22/TriangleShade.swift:43 | none named (parameter; in2-28 fixture uses 0.6) | in2-22 README |
| 49 | Draw order of triangles with no usable z (nil first, input order) | in2-22 | nil first: in2-22/TriangleShade.swift:66-67 | none named | in2-22 README; DESK 1630 |
| 50 | Light vector default | in2-22 | (0, 0, 1): in2-22/TriangleShade.swift:43 | none named | in2-22 header line 9 |
| 51 | Triangle vertex order follows sorted role names, so winding follows names | in2-28 WireFrameFill | in2-28/WireFrameFill.swift:5-7 | none named; product winding not read | DESK 1700; in2-28 README |
| 52 | Role with no position counts as non-finite vertex (brightness 0, draws first) | in2-28 | in2-28/WireFrameFill.swift:9 | none named | in2-28 README |
| 53 | Role with position and no z uses missing-z constant | in2-28 | 1.0 default: in2-28/WireFrameFill.swift:10 | none named | in2-28 README |
| 54 | Hand input tie rule: both buffers see hands | in2-26 HandInputChoice | keep current buffer: in2-26/HandInputChoice.swift:10, 79 | none named | DESK 1700; in2-26 README |
| 55 | Copy n>0 and full n=0 | in2-26 | use copy: in2-26/HandInputChoice.swift:9 | none named | in2-26 README |
| 56 | First choice and neither-sees-hand rule | in2-26 | first choice copy, neither keeps current: in2-26/HandInputChoice.swift:11, 40, 80 | none named | DESK 1700; in2-26 README |
| 57 | Second log line text and timing (on buffer change, not per frame) | in2-26 | `[hand] buffer=<copy\|full> <w>x<h> n=<count>` on first decision and change: in2-26/HandInputChoice.swift:18 | per frame (one flag) | in2-26 README |
| 58 | Input log line uses the size of the buffer actually used | in2-26 | as stated | none named | in2-26 README judgment call |
| 59 | `fullSizeSwitch` default | in2-26 | ON (true): in2-26/HandInputChoice.swift:54-55 (from the packet) | off = copy always | in2-26 README |
| 60 | Eye rect, L missing: left eye = whole frame rect | in2-27 EyeRectResolver | in2-27/EyeRectResolver.swift:84-86 | drift calculation (not done) | DESK 1700; in2-27 README |
| 61 | R published without L: not drawn (pair is all or nothing) | in2-27 | in2-27/EyeRectResolver.swift:83-88 (R is dropped from `rects`) | draw R alone | DESK 1700; in2-27 README |
| 62 | Unusable frame size with no L gives no rects plus the missing line | in2-27 | in2-27/EyeRectResolver.swift:87-88 | none named | in2-27 README |
| 63 | Eye rect parsing rules (upper-case L or R, exactly 5 tokens, duplicates: last good line wins) | in2-27 | as stated in in2-27/EyeRectResolver.swift:59-70 | none named | in2-27 README |
| 64 | Layer-check wrapper: crash = non-zero exit of layer_check.py; missing SUMMARY counts as crash; layer_check.py CLI form assumed | in2-20 ci/layer-check.sh | exit 2 on those cases, report-only exit 0 otherwise: in2-20/ci/layer-check.sh | none named | in2-20 README judgment calls |
| 65 | Mac compile and real runs stay with goreda | in2-18, 19, 21..28, 20 | not compiled or run on Darwin; layer-check not run on the real Package.swift | none (a task, not a choice) | DESK 1630, 1700 |
| 66 | MSL shader twin held: fragment entries not wired, `HOOKED_pos/size` and `target_size` contract | in2-2 v2 | GLSL integrates, MSL held (files not on bridge) | owner/architect input; no alternatives named | DESK 1530 |
| 67 | Which 3D-log or owner inputs the cards need (ExportLeasePixelSource, ExportStartAssembly, PlayerPeerObservation; objects 68db5274, 3c8a65bc; cards 07/09 premise one process or two) | cards 07..20 retargets (1ns-7) | no code | one process (replace-on-attach) or two processes | DESK 1530 (1ns-7) |
| 68 | Whole files for the three declaring types (ThreeDDiskLine, CameraPipFormat, CameraPipServer) | 1ns-21 / 1ns-25 | not in snapshot | goreda greps ffb1ee73 and posts the files | DESK 1700 (1ns-25), 1625 |
| 69 | Missing in2 whole files before integrating in2-4, 6, 9, 11, 15, 16 and partly-listed rows | in2-29 r2 | not on bridge | none (a supply task) | DESK 1700 |

Notes on scope:
- Points 65 to 69 are things the desk text hands to goreda (a check or a supply), not author proposals. They are listed because the row asks for every point left to goreda; drop them if the desk wants only choices.
- Points not listed because the sources name no goreda choice: in2-20 integration, 1ns-8, 1ns-16, 1ns-19, 1ns-20, 1ns-24, 1ns-26 decisions.
- Ranges point at a block, not one statement. Lines inside 1ns-12/M1A-PATCH.diff are named by content.

Count: 69 rows (counted by script on the table). By group: M1a and in2-19 12 (1-12); M1b and in2-18 7 (13-19); PollDiff and MaskSmoother 3 (20-22); crop and wire step 6 (23-28); in2-23 7 (29-35); in2-24 and in2-25 8 (36-43); in2-22 7 (44-50); in2-28 3 (51-53); in2-26 6 (54-59); in2-27 4 (60-63); in2-20 1 (64); goreda tasks from desk text 5 (65-69).
Not done / not measured: no Swift compiled or run here; code line numbers were read, not executed; in2-15, in2-16, P2 and the M1a target files are not on the bridge so their defaults are unread.
