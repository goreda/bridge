# REACH, one row per lab return (block dia-20261207-1545, section F row 11)

Written by the bridge desk 2026-12-07 16:05. Rule: a return that is only mirrored on the bridge is not work done. "Fate" is the desk decision. "Integrated sha" stays empty until goreda integrates and records a commit; the desk records no sha it has not seen. "Caller" is where the product would call it.

| Return | Lab | Mirrored here | Fate (desk) | Integrated sha | Caller / reach |
| --- | --- | --- | --- | --- | --- |
| 1ns-1 AUDIT | 1ns | yes | integrate as audit of record | none recorded | feeds rows in2-1r3, P1r2, P2r2 |
| 1ns-2 STALE | 1ns | yes | integrate | none recorded | port set, 1ns-9, 1ns-21 |
| 1ns-3 RECITE | 1ns | yes | integrate with revise note | none recorded | cards 07..20 retargets |
| 1ns-4 LEDGER-CHECK | 1ns | yes | integrate | none recorded | 1ns-8 patch |
| 1ns-5 REVIEW (r1 partial, r2) | 1ns | yes (REVIEW.md partial, REVIEW-r2.md sha256 42275543... verified) | r2 integrate as review of record: layer_check fit for CI report-only with conditions F1, F2, F8, F9 (row in2-36); F4 (layer of BridgeDemux, StereoLookNativeContract) needs an owner or architect ruling | none recorded | in2-5, in2-14, in2-20 |
| 1ns-6 M1A-PLACEMENT | 1ns | yes | integrate | none recorded | M1a, WL-12 |
| 1ns-7 RETARGET | 1ns | yes | integrate | none recorded | cards 07..20 |
| 1ns-8 LEDGER-PATCH | 1ns | yes | integrate (12 rows, evidence text only) | none recorded | gorav LEDGER.tsv |
| 1ns-9 ported checks | 1ns | yes | integrate after the Mac compile (1ns-15 found 0 non-compiling lines) | none recorded | CameraWireframeChecks (WL-15) |
| 1ns-10 TAG-SITES | 1ns | yes | integrate | none recorded | M1b wiring |
| 1ns-11 RECHECK | 1ns | yes | integrate | none recorded | 1ns-7 cites |
| 1ns-12 M1A-PATCH.diff | 1ns | yes | REVISE (open owner points parked) | none | WL-12 M1a |
| 1ns-13 M1B-WIRING | 1ns | yes | integrate as plan | none recorded | M1b |
| 1ns-14 RECITE-21-40 | 1ns | yes | integrate | none recorded | cards 21..40 |
| 1ns-15 PORT-REVIEW | 1ns | yes | integrate | none recorded | 1ns-9 |
| 1ns-16 RECHECK-21-40 | 1ns | yes | integrate (12 of 13 confirmed) | none recorded | cards 21..40 retargets |
| 1ns-17 M1A-REVIEW | 1ns | yes | integrate; owner decisions parked | none recorded | M1a patch (1ns-12) |
| 1ns-18 CARDS-STATUS | 1ns | yes | integrate (40 cards: 15 applied, 11 open, 5 wrong target, 3 stale, 6 unknown) | none recorded | owner supply list |
| 1ns-19 LEDGER dry-run | 1ns | partial: apply.py mirrored (sha256 4a971cbd... verified against the page, the earlier mismatch was the desk's rebuild); LEDGER.patched.tsv only as a 25-line page excerpt, full file is in the lab bundle | integrate the result (12 rows, 680 lines, column 7 only) | none recorded | 1ns-8 patch |
| 1ns-20 BEFORE-CHECK | 1ns | yes (BEFORE-CHECK.md, check.py) | integrate: 5 of 7 matched; row 5 range one line short, row 17 no range | none recorded | 1ns-13 (fix row 1ns-23) |
| 1ns-21 STALE-BATCH | 1ns | yes (3 files) | integrate; whole files wait for the Mac compile (portable 67, needs-file 6, darwin-only 2 of 75) | none recorded | CameraWireframeChecks, CameraPipLayoutChecks |
| 1ns-22 VENDOR-REVIEW | 1ns | yes | read-only map; BLOCKED on WL-14 ruling; summary for the architect in returns/1ns-22/ARCHITECT-SUMMARY.md | none | WL-14 |
| in2-7 FaceHold | in2 | yes, returns/in2-7/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | D3 face hold; in2-24 |
| in2-8 HandDepthStyle | in2 | yes, returns/in2-8/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate module; no visible effect without joint z | none recorded | hand draw; blocked on z source |
| in2-9 MeshTriangles | in2 | yes, returns/in2-9/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | revise, then in2-9 r2 integrate | none recorded | mesh fill (in2-22) |
| in2-10 WireStroker | in2 | yes, returns/in2-10/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | WL-8 font wf; in2-23 |
| in2-11 WireFitFixtures | in2 | yes, returns/in2-11/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | fit/cover tests |
| in2-12 WireFrameStep | in2 | yes, returns/in2-12/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | wire overlay step |
| in2-1 r3 SeekLandingStateMachine | in2 | yes, returns/in2-1-r3/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | M1b, no call site yet |
| in2-5 v2 layer_check | in2 | yes, returns/in2-5-v2/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate as evidence | none recorded | CI report-only (in2-20) |
| in2-P1 r2 CameraPipLayout | in2 | yes, returns/in2-P1-r2/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | PipLayer.swift paste-in |
| in2-P2 r2 MaskSmoother | in2 | yes, returns/in2-P2-r2/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | GorEffects paste-in |
| in2-2 v2 shader twin | in2 | yes, returns/in2-2-v2/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | GLSL integrate, MSL held | none recorded | P23; MSL not wired |
| in2-9 r2 MeshTriangles | in2 | yes, returns/in2-9-r2/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | in2-22 |
| in2-13 SeekTagAdapter | in2 | yes, returns/in2-13/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate module | none recorded | M1b sites (1ns-13) |
| in2-14 layer_check r3 | in2 | yes, returns/in2-14/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | CI |
| in2-15 GorAVLogLines | in2 | yes, returns/in2-15/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | WL-12 M1a |
| in2-16 PollDiff r2 | in2 | yes, returns/in2-16/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | PollApplyGate |
| in2-17 WireCropVariants | in2 | yes, returns/in2-17/ (whole files from the in2 data bundle; byte size matches the entry; unchanged-file sha256 cross-checked against later entries; Mac compile pending) | integrate | none recorded | crop mode |
| in2-4 HeadTrackingFilter (One Euro) | in2 | yes, returns/in2-4/ (whole files, byte size matches the entry) | integrate as fixtures; the verbatim claim was made against tip 199728af, goreda rechecks it against ffb1ee73 before pasting | none recorded | Sensing.swift HeadTracker.OneEuro |
| in2-6 BlinkHarness | in2 | yes, returns/in2-6/ (whole files, byte size matches the entry) | integrate as fixtures; the finding that sampledWell is false at 15 Hz is a goreda point (no threshold changed), and BlinkControlDetector was not in the attached Eyes.swift | none recorded | Eyes.swift blink |
| in2-18 SeekTagAdapter r2 | in2 | yes, returns/in2-18/ (5 files; bundle sha256 75c80852... matches, file sha256 match the entry; desk EXECUTED: sha and secret scan only) | integrate | pending goreda, Mac compile | M1b sites; frame0 gate poll still fails at >= (open) |
| in2-19 GorAVLogLines r2 | in2 | yes, returns/in2-19/ (bundle sha256 b940e409... matches) | integrate | pending goreda | WL-12 M1a; placeholder default none vs "-" and basename of "/" parked for goreda |
| in2-20 ci/layer-check.sh | in2 | yes, returns/in2-20/ (bundle sha256 1cf8df16... matches); desk ran run_ci_tests.py: ALL PASS, and the script on fixture-clean (exit 0) and fixture-r3 (2 FAIL, exit 0) | integrate | pending goreda | CI report-only; no workflow file touched |
| in2-21 WireFrameStep r2 | in2 | yes, returns/in2-21/ (bundle sha256 e... matches) | integrate | pending goreda | crop mode param, default centreCover; entry says 13 earlier checks, packet said 15 |
| in2-22 TriangleShade | in2 | yes, returns/in2-22/ (bundle sha256 782b6224... matches) | integrate module; z direction, winding, back-face 0 are proposals for goreda | pending goreda | mesh fill |
| in2-23 WireGlyphRun | in2 | yes, returns/in2-23/ (bundle sha256 8a37f864... matches) | integrate (first, with in2-24) | pending goreda | A1 WL-8 font wf glyph geometry; maxStamps 256 is a proposal |
| in2-24 FaceHoldMachine | in2 | yes, returns/in2-24/ (bundle sha256 7cef4e4e... matches) | integrate (first) | pending goreda, Mac compile | A1 WL-34 B5/D3 face-hold; priority fail>hand>conf is a proposal |

| 1ns-23 M1B-WIRING r2 | 1ns | yes (M1B-WIRING.md sha256 53fb893a... verified, CHECK-OUTPUT.txt verified) | integrate; replaces returns/1ns-13/M1B-WIRING.md (lab: check.py matched 7 of 7, EXECUTED by the lab) | none recorded | M1b |
| 1ns-24 VENDOR-RECHECK | 1ns | yes (sha256 verified) | integrate as evidence: counts 433/878/412/21/466/34 all exact, 50 of 51 rows match, 1 loose wording; symlink caveat added to the architect summary | none | WL-14 ruling |
| 1ns-25 NEEDS-FILE | 1ns | yes (sha256 verified) | integrate as finding: ThreeDDiskLine, CameraPipFormat, CameraPipServer are not in the snapshot (source_commit 2ddfc14e, older than ffb1ee73); the 6 needs-file checks stay needs-file; goreda greps ffb1ee73 and posts the declaring files | none | 1ns-21 checks |
| 1ns-26 REACH-AUDIT | 1ns | yes (sha256 50baefdd... verified) | integrate: 20 of 22 1ns rows matched; the 2 misses (1ns-5 caller, 1ns-19 result with no folder) and the Mirrored cells for in2-2 v2, P1 r2, P2 r2 are fixed in this file | none | REACH |
| in2-25 WireFrameStep r3 | in2 | yes, returns/in2-25/ (bundle sha256 77dcac2d... matches, file sha256 match the entry) | integrate; the step in in2-28 builds on it | pending goreda, Mac compile | A1: composes in2-23 and in2-24; FaceHold and machine outputs stay separate |
| in2-26 HandInputChoice | in2 | yes, returns/in2-26/ (bundle sha256 3ab47660... matches) | integrate; tie rules are author proposals | pending goreda | D1 |
| in2-27 EyeRectResolver | in2 | yes, returns/in2-27/ (bundle sha256 3f0dcb64... matches) | integrate; L-missing and R-without-L rules are author proposals | pending goreda | D2 |
| in2-28 WireFrameFill | in2 | yes, returns/in2-28/ (bundle sha256 2a293cde... matches) | integrate on top of in2-25 (its WireFrameStep.swift supersedes in2-25's); winding by sorted role name and missing z = 1.0 are proposals | pending goreda | mesh fill, in2-22 |
| in2-29 manifest (r1 and r2) | in2 | yes, returns/in2-29/ and returns/in2-29-r2/ (bundle sha256 match) | integrate as evidence only; r2 counts replace r1 (58 archives, 283 files; 14 fully, 15 partly, 29 not on the bridge); the author's README still says 57 | none | bridge completeness |

| 1ns-27 IN2-REVIEW | 1ns | yes (sha256 c3453aa5... verified) | integrate: 7 returns, hashes and PASS counts match; one FAIL: in2-18 SeekLandingStateMachine.swift holds a public test enum with print calls (row in2-37) | none | in2-18..24 |
| 1ns-28 COMPOSE-REVIEW | 1ns | yes (sha256 83caa2c8... verified) | integrate: 4 of 5 checks yes; winding is not a parameter and one equality case is missing (row in2-38) | none | in2-25..28 |
| 1ns-29 PARKED-POINTS | 1ns | yes (sha256 6723c58d... verified) | integrate as the table of points left to goreda; not asked as a batch | none | goreda points |
| 1ns-30 PUBLIC-SCAN | 1ns | yes, PUBLIC-SCAN.md (sha256 08ae6506... verified); PATHS.tsv is bundle only | integrate as finding; needs goreda or owner action, see DESK-DECISIONS-1745 (key-shaped literal, font files in snapshots/, build output) | none | repo public safety |
| in2-30 WireLogCollector | in2 | yes, returns/in2-30/ (bundle sha256 6b0f0904... matches) | integrate; in-frame order wire, hand, eye, face is a proposal | pending goreda | D1/D2/D3 logs |
| in2-31 StampQuads | in2 | yes, returns/in2-31/ (bundle sha256 e6ecbe0e... matches) | integrate (A1 WL-8); vertex order is the author's | pending goreda | WL-8 font wf |
| in2-32 SeekLandingStateMachine r4 + ExactElapsed | in2 | yes, returns/in2-32/ (bundle sha256 2ba6caf6... matches, SHA256SUMS OK) | integrate; embedded test enum to be moved first (row in2-37); +inf via .tick now refused, gate poll still >= | pending goreda, Mac compile | M1b |
| in2-33 Wire90Frames | in2 | yes, returns/in2-33/ (bundle sha256 65bcfb04... matches) | integrate as test support only, no product use | pending goreda | fixtures |
| in2-34 FaceHoldMachine r2 | in2 | yes, returns/in2-34/ (bundle sha256 641a36b4... matches, SHA256SUMS OK) | integrate (A1 WL-34); supersedes the in2-24 machine file; defaults unchanged, priority and leave count are goreda's choice; the R1 reference file is TEST-ONLY | pending goreda, Mac compile | D3 face hold |
| in2-35 INDEX | in2 | yes, returns/in2-35/INDEX.md (sha256 verified) | evidence only | none | bridge completeness |

| 1ns-31 IN2-REVIEW-2 | 1ns | yes (sha256 e13a1ca6... verified) | integrate: in2-30..34 hashes and counts match; the one FAIL is the test enum with prints in in2-32's machine (fixed by in2-37) | none | in2-30..34 |
| 1ns-32 MACHINE-DIFF | 1ns | yes (sha256 f1d39505... verified) | integrate: r4 vs r3 is 3 hunks, 2 touch the deadline compare, 0 touch event or state types, 0 touch the embedded tests | none | in2-32 |
| 1ns-33 TREE-INVENTORY | 1ns | yes (sha256 23b8a98c... verified) | integrate as inventory: 26005 tracked files, native/build* 8014 files (6425 binary), 11 symlinks; for goreda, no deletions proposed | none | tree pruning |
| 1ns-35 REACH-AUDIT-2 | 1ns | yes (sha256 c7b42954... verified) | integrate: 8 of 8 1ns rows match; of 18 in2 rows 17 match, 1 miss (in2-18 file count, fixed here) | none | REACH |
| 1ns-36 OPEN-BY-ACTOR | 1ns | yes (sha256 def6d10c... verified) | integrate as the list of open items by actor; no security items in it | none | open items |
| in2-36 layer_check r4 | in2 | yes, returns/in2-36/ (bundle sha256 a31149bc... matches, SHA256SUMS OK); desk ran run_ci_tests.py and run_fixtures.py: ALL PASS, and layer-check.sh on fixture-clean (SUMMARY FAIL=0) and fixture-zero (exit 2 text) | integrate; exit 2 under --report-only and CI handling of 2 are goreda's choice | pending goreda | CI (F1, F2, F3, F8, F9) |
| in2-37 SeekLanding test enum moved | in2 | yes, returns/in2-37/ (bundle sha256 477ed1a5... matches, SHA256SUMS OK) | integrate; replaces the machine in in2-32 and in2-18; line 5 comment is stale (one edit) | pending goreda, Mac compile | M1b |
| in2-38 WireFrameFill r2 | in2 | yes, returns/in2-38/ (bundle sha256 69fe4dc9... matches, SHA256SUMS OK) | integrate; winding default sorted | pending goreda | mesh fill |
| in2-39 GatePollComparison, CropConfig | in2 | yes, returns/in2-39/ (bundle sha256 7ed080f7... matches, SHA256SUMS OK) | integrate; seek/ builds on in2-37 and wire/ on in2-38; defaults unchanged | pending goreda | gate poll, crop mode |
| in2-40 one-target build | in2 | yes, returns/in2-40/ (bundle sha256 matches, SHA256SUMS OK) | integrate as evidence: 18 product files build as one module (lab EXECUTED on Linux swiftc); leave-out list per name in its README | none | integration set |

No row is marked rejected. Superseded: in2-1 r1, in2-2 v1 (rejected in 1ns-1 as superseded). Rows tied to A1 from this block: in2-23, in2-24, 1ns-21, 1ns-22. All in2 rows 18..40 are decided as of 18:10; none ran on Darwin (Linux Swift 6.0.3 harness only, not swift test).
