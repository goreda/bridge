# 1ns-36 OPEN-BY-ACTOR

Row: 1ns-36, lab 1ns. Source clone: https://github.com/goreda/bridge.git at 13c3804b5843c50f9c3ec99aaea3d5a571d055b2.
Label for every row: READ-ONLY (text read from the clone, nothing compiled, run or verified against the product tip). The "source" column is file:line in that clone; R = REACH.md, D1500..D1745 = returns/DESK-DECISIONS-20261207-HHMM.md, README paths are under returns/.
No ranking, no recommendations. Items are copied as the sources word them. Where a source names no actor, the item is in the last group. Where two sources name different actors for the same item, it appears once per source.
Scope read: REACH.md, the 8 DESK-DECISIONS files, the 1ns-36 TASK.md, QUEUE-1NS.md, and the READMEs under returns/ (1ns-8, 1ns-12 and 46 in2 READMEs). Return folders with no README (most 1ns-N) were not searched for items. Large per-row file bodies (M1B-WIRING.md and similar) were not read; D1700:6 says its open items are listed at the end of that file, so those are not itemised here.
Excluded by the row rule (no security items): D1745:20-24 (the 1ns-30 public-safety block; its actor is "goreda or owner") and R:69. Not counted below.

## A. goreda (Mac compile, grep at the tip, integrate, pick)

| # | Item | Source |
| --- | --- | --- |
| A1 | Integrate and record a commit sha for every row decided INTEGRATE; sha column reads "none recorded", "none" or "pending goreda" | R:7-75 (header rule R:3; pending goreda at R:48-54, 60-64, 70-74) |
| A2 | Mac compile of 1ns-9 CameraWireframeChecks and CameraPipLayoutChecks; then 1ns-9 moves from hold to INTEGRATE. Two compile risks named: line 221 type-checker load, line 151 SpineTrafficColors | R:15; D1530:10; D1600:12 |
| A3 | 1ns-21 whole files hold for the Mac compile (portable 67, needs-file 6, darwin-only 2 of 75) | R:27; D1625:11 |
| A4 | Grep ffb1ee73 on the Mac and post whole the declaring files of ThreeDDiskLine, CameraPipFormat, CameraPipServer (not in the snapshot); the 6 needs-file checks wait on this | R:58; D1700:8; D1500:9 |
| A5 | 1ns-12 / M1a patch: open decision points (reason placeholder '-' vs 'none'; present line only under GORAV_D8_PROBES). Patch dry-run only, not compiled. Remote open (open(url:)) is not covered | R:18, 23; D1600:9; D1625:7; 1ns-12/README.md:4, 7, 11-15 |
| A6 | GORAV_D8_PROBES define: none found in the snapshot, so hunk 3 compiles out in a normal build; "present" definition (encodeEnd to commitEnd) is the lab's assumption | 1ns-12/README.md:12-13 |
| A7 | 1ns-13 M1B plan, open items for goreda: R5 row 15 in or out; no pump source for Frame0Poll submitted, nilSubmitIDs, stalePulls; closure isolation for seekMachine unverified; videoCommitted and videoRefused feeds not on the owner list (machine stays in seeking without them); elapsed uses whole seconds | D1600:10 |
| A8 | 1ns-23 M1B-WIRING r2: "open items for goreda are listed at the end of the file" (file body not read here) | D1700:6 |
| A9 | 1ns-10 TAG-SITES: nothing calls the state machine yet; feed from seekCounter, tag rows 1, 4, 5, 15, 17, 19, 21; recheck lines on 48ebddc | D1530:11 |
| A10 | 1ns-6 placement: three line numbers from the snapshot, recheck on gorav main | D1500:13 |
| A11 | 1ns-8 LEDGER patch: other rows stay "check on main"; CAP-frame-tap target part stays, check on main | D1530:9; 1ns-8/README.md:22 |
| A12 | 1ns-17 owner points parked (basename in open line, '-' vs 'none', present line only under GORAV_D8_PROBES); 1ns-17 lists them, remote open not covered | D1625:7; R:23 |
| A13 | in2-19 GorAVLogLines r2: placeholder default "none" vs "-" and basename of "/" ("" vs "/") parked for goreda; not compared with the exact patch text | R:49; D1630:13; in2-19/README.md:3, 5, 7 |
| A14 | in2-15 GorAVLogLines: three placements not wired; line numbers from the older snapshot not rechecked on 48ebddc | D1600:24; in2-15/README.md:23 |
| A15 | in2-1 r3 / frame0 gate poll still fails at >= (not unified); call sites not wired, which sites tag is unverified | D1530:19; in2-1-r3/README.md:4, 7 |
| A16 | in2-13 / in2-18 SeekTagAdapter: needs seekCounter call sites; shell wiring, rows 4/5/8/15/21 closures not run; 1ns-10 lines not rechecked on 48ebddc; Double cannot separate 10 s + 1 attosecond (integer compare in the machine not done); frame0 gate still >= | R:41, 48; D1600:24; D1630:12; in2-13/README.md:12-19; in2-18/README.md:11-12, 16 |
| A17 | in2-32 SeekLandingStateMachine r4: Mac compile pending; +inf via .tick now refused (revert is one line if goreda wants); gate poll still >=; wiring and Darwin build not run | R:72; D1745:13; in2-32/README.md:12, 18 |
| A18 | in2-24 / in2-34 FaceHoldMachine: Mac compile; priority (fail>hand>conf) and leave count are goreda's choice; r2 supersedes the in2-24 machine file; wiring and real face data not run | R:54, 74; D1630:8; D1745:15; in2-24/README.md:5, 9; in2-34/README.md:17-18 |
| A19 | in2-23 WireGlyphRun: Mac compile; maxStamps 256, axis 100...900, lineWidth 0.01 are proposals; mesh/hand fixture groups synthetic | R:53; D1630:9; in2-23/README.md:5-9 |
| A20 | in2-25 WireFrameStep r3: pending goreda and Mac compile; hold and FaceHold outputs kept separate (merging is goreda's call) | R:60; in2-25/README.md:7, 10 |
| A21 | in2-26 HandInputChoice: tie rules are author proposals; real Vision calls and wiring not run | R:61; D1700:11; in2-26/README.md:3, 9 |
| A22 | in2-27 EyeRectResolver: L-missing and R-without-L rules are proposals; wiring into WireGeometry.rects not run | R:62; D1700:12; in2-27/README.md:5, 8 |
| A23 | in2-28 WireFrameFill: integrate on top of in2-25; winding by sorted role names and missing z = 1.0 are proposals; real mesh z and winding not read | R:63; D1700:13; in2-28/README.md:5, 8 |
| A24 | in2-21 WireFrameStep r2: cropMode default centreCover is a goreda and owner pick; tracked centre is the in2-17 definition, not the shader's; view wiring not run | R:51; D1630:10; in2-21/README.md:6-7 |
| A25 | in2-22 TriangleShade: z direction, winding, back-facing 0 vs double-sided, fallback 0.0, nil-z order are author proposals | R:52; D1630:11; in2-22/README.md:9-10 |
| A26 | in2-30 WireLogCollector: in-frame order wire, hand, eye, face is a proposal; wiring and real log output not run | R:70; in2-30/README.md:4, 8 |
| A27 | in2-31 StampQuads: vertex order is the author's; GPU/drawing and wiring not run | R:71; in2-31/README.md:6, 9 |
| A28 | in2-33 Wire90Frames: test support only, pending goreda; Darwin and wiring not run | R:73; in2-33/README.md:19 |
| A29 | in2-20 layer-check.sh: pending goreda; real GitHub Actions run, macOS sh, real gorav Package.swift and map not run; "Not run on the real Package.swift" | R:50; D1630:14; in2-20/README.md:6 |
| A30 | in2-14 layer_check.py r3: CI wiring and the full gorav tree with code bodies not run (CI report-only step is row in2-20) | R:42; D1600:24; in2-14/README.md:31 |
| A31 | in2-16 PollDiff r2: goreda decides torrentStopped bucket and >= vs >; check whether the target allows public types; integration with PollApplyGate not run | R:44; D1600:20; in2-16/README.md:8-9 |
| A32 | in2-P2 r2 MaskSmoother: goreda picks changeReference (smoothedState default or previousRaw); check the target is internal (public dropped unverified); GorEffects integration not run | D1530:21; in2-P2-r2/README.md:5-6, 9 |
| A33 | in2-P1 r2 CameraPipLayout: paste into PipLayer.swift; macOS compile against AppKit/QuartzCore not run | R:37; in2-P1-r2/README.md:7 |
| A34 | in2-17 WireCropVariants: goreda maps shader target_x/y into the tracked centre (space of target_x/y unknown); wiring into WireGeometry.path not run | D1600:21; in2-17/README.md:18, 20 |
| A35 | in2-11 WireFitFixtures: crop-fit target_x/y tracking check ("check after the next test") and macOS overlay path not run | in2-11/README.md:11; D1500:22 |
| A36 | in2-10 WireStroker: macOS drawing step on Darwin (CoreText glyph lookup, AppKit drawing, variable-font instantiation) not run | in2-10/README.md:9 |
| A37 | in2-12 WireFrameStep: goreda wires the step into the wire overlay; wireWeight drives only the font axis (proposal 100...900); swift test and Darwin not run | D1500:25; D1530:18; in2-12/README.md:5-6 |
| A38 | in2-7 FaceHold and in2-8 HandDepthStyle: integration onto the gor delivery branch on Darwin; maxHoldFrames 10, overlap 0.20, style bounds are proposals | R:29-30; in2-7/README.md:9-13; in2-8/README.md:9-13 |
| A39 | in2-9 / in2-9 r2 MeshTriangles: Mac compile pending; goreda decides whether the asymmetry is intended (r1 README); no fill caller yet | R:31, 40; D1500:20; D1530:25; in2-9/README.md:11; in2-9-r2/README.md:7 |
| A40 | in2-4 HeadTrackingFilter: goreda rechecks the verbatim claim against ffb1ee73 (claimed against 199728af) before pasting into Sensing.swift | R:46; in2-4/README.md:9 |
| A41 | in2-6 BlinkHarness: finding that sampledWell is false at 15 Hz is a goreda point; BlinkControlDetector was not in the attached Eyes.swift | R:47; in2-6/README.md:5 |
| A42 | in2-2 v2 shader twin: MSL held until goreda's Metal compile check; fragment entries NOT WIRED | R:39; D1530:22; in2-2-v2/README.md:53-57, 84 |
| A43 | in2-29 r2: goreda needs the missing whole files before integrating in2-4, 6, 9, 11, 15, 16 and the partly-listed rows (9 fully, 15 partly missing). D1715:3 later mirrors in2-4, 6, 9, 11, 15, 16 and others; the sources do not say whether this need is cleared | R:64; D1700:14; D1715:3 |
| A44 | 1ns-29 PARKED-POINTS: table of points left to goreda, "not asked as a batch" | R:68; D1745:9 |
| A45 | in2-1 r3 / in2-P3 and other READMEs also say "goreda copies the file in" (P1, P2 older READMEs) or Mac integration NOT_RUN | in2-P1/README.md:36-37; in2-P2/README.md:36-37; in2-P3/README.md:33 |
| A46 | Integration order for the in2 files is stated (latest list) | D1745:18 |

## B. owner

| # | Item | Source |
| --- | --- | --- |
| B1 | Joint z: no visible effect from in2-8 until the product supplies joint z (open question for the owner) | D1500:19; in2-8/README.md:9 |
| B2 | Centre-cover or tracked crop: decided by the next owner 3D log (D1500) / "Owner decides" (D1600) | D1500:22; D1600:21; in2-17/README.md:17-19 |
| B3 | P3: two one-line owner decisions (torrentStopped bucket; >= vs >). D1600:20 words the same pair as goreda's | D1500:8 |
| B4 | 1ns-7 needs from owner: ExportLeasePixelSource, ExportStartAssembly, PlayerPeerObservation files; objects 68db5274 and 3c8a65bc; card 07/09 premise (replace-on-attach in one process, or two) | D1530:8 |
| B5 | R5: audio-track re-anchor in or out of M1b (owner decision at D1530:11; "open items for goreda" at D1600:10) | D1530:11; D1600:10 |
| B6 | 1ns-12 owner call: open line prints file basename; 1ns-17 parks owner points | D1600:9; D1625:7 |
| B7 | Owner must supply list for the 40 cards (card list is in 1ns-18) | D1625:8; R:24 |
| B8 | in2-2 v2 MSL: HOOKED_pos/size and target_size contract is owner or architect input | D1530:22 |
| B9 | F4: layer of BridgeDemux and StereoLookNativeContract needs an owner or architect ruling; parked | R:11; D1745:6 |
| B10 | in2-34 priority and leave count to ship stay with goreda and the owner | in2-34/README.md:17 |
| B11 | in2-21 cropMode default: goreda and the owner pick | in2-21/README.md:6 |

## C. architect

| # | Item | Source |
| --- | --- | --- |
| C1 | WL-14 ruling: 1ns-22 BLOCKED on it; summary in returns/1ns-22/ARCHITECT-SUMMARY.md (symlink caveat added by D1700:7) | R:28; D1625:12; D1700:7; QUEUE-1NS.md:18 |
| C2 | F4 ruling (owner or architect), see B9 | R:11; D1745:6 |
| C3 | MSL contract input (owner or architect), see B8 | D1530:22 |

## D. a lab row

| # | Item | Row | Source |
| --- | --- | --- | --- |
| D1 | Apply layer_check conditions F1, F2, F8, F9 | in2-36 | R:11; D1745:6 |
| D2 | Move the public SeekLandingTests enum (lines 327-660 of the in2-18 machine file, print calls) out of the machine file; until then paste the machine without it. in2-32 is integrate after in2-37 | in2-37 | D1745:7, 13; R:66, 72 |
| D3 | Winding is not a parameter; one equality case missing | in2-38 | D1745:8; R:67 |
| D4 | Report-only CI step for layer_check | in2-20 (returned; see A29) | D1600:24 |
| D5 | Fix for 1ns-20 row 5 range one line short and row 17 with no range | 1ns-23 (returned, integrated D1700:6) | R:26; D1625:10 |
| D6 | Card 22 asks for a numbered citation (cards 21/22 close as applied) | none named | D1625:6 |

## E. no actor named in the source

| # | Item | Source |
| --- | --- | --- |
| E1 | 1ns-3 revise note: several TRUE rows carry UNKNOWN symbols because the cards name none (row 1ns-7 later asks for them) | D1500:10 |
| E2 | 1ns-14: card links for 21..40 point at packets/199ef/ but files are at 199ef/ (repo root); cards 31 and 35 blob mismatch | D1600:11 |
| E3 | 1ns-11: one cited line off by one (overlayWin line 85, not 84); card 19 path is UI/ExportMenu.swift | D1600:8 |
| E4 | 1ns-19: LEDGER.patched.tsv only as a 25-line page excerpt, full file in the lab bundle | R:25 |
| E5 | 1ns-30: PATHS.tsv is bundle only, not mirrored | R:69; D1745:2 |
| E6 | in2-29 README still says 57 archives; r2 counts say 58 | R:64; in2-29-r2/README.md:2 |
| E7 | in2-21: entry says 13 earlier checks, packet said 15 (flagged) | R:51; in2-21/README.md:5 |
| E8 | Desk did not see in2 bytes for some rounds: H-0797..H-0803 and H-0804..H-0808 judged from entry text; H-0809..H-0815 not seen in the 1625 round | D1530:3; D1600:3; D1625:2 |
| E9 | Desk ran no Swift on any round (none installed); no Darwin compile of any in2 file | D1630:2; D1700:2; D1745:2; R:77 |

## Count line

Open items: A 46, B 11, C 3, D 6, E 9. Total rows 75. Overlaps: B8/C3, B9/C2, A31/B3, A35/B2, A5/B6, A12/B6, A24/B11, A18/B10 name the same underlying item under two actors, so distinct items are fewer than 75. Excluded: 1ns-30 public-safety block (D1745:20-24, R:69).

## Not done, not measured

- No file or test was run; nothing here is EXECUTED. All rows are READ-ONLY.
- Return folders without a README were not searched (the 1ns-N result files other than 1ns-8 and 1ns-12 were not opened).
- in2-1, in2-1-r2, in2-2, in2-2-v1, in2-3, in2-5, in2-P1, in2-P2, in2-P3 READMEs are older and were only keyword-searched; items there that a later round replaced are listed only where noted (A45).
- Line numbers were taken from the clone at the commit above; whether each item is still open after that commit was not checked.
- No product source, fonts or grain files were opened.
