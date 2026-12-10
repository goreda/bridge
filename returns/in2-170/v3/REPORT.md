# in2-170 return: sub-start property path over the cue output
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-170/TASK.md. LEDGER row PROP-sub-start.

TREE: public bridge snapshot gorav-d323efd5. Both named files exist there (Sources/GorAVSubtitles/SubtitleCueOutput.swift, Sources/cue-output-tests/main.swift); no deviation needed beyond the standing one: card base goreda/gorav main b2521a2 is private (auth prompt; cards forbid private trees), so the newest public gorav tree on the bridge is used and named. Fixture packs kits/sidecar-fixtures and kits/cue-batch-fixtures are not in the snapshot; they are copied in from the bridge top-level kits/ (same source as the in2-161 runs), otherwise the target's two pre-existing pack rows fail on missing files.

EXECUTED on the snapshot tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleCueOutput.swift only. Added SubtitleCueOutput.subStart(session:clock:controller:slot:): the start time of the cue on screen at a presentation time, nil when no cue is on screen (no invented zero). Same fencing as sample(): wrong session or non-finite clock answers nil. Pure read: no state change, no counters advance, safe to poll alongside the emit-on-change stream. A cue genuinely starting at 0 answers 0 (a real start, not a placeholder).
- Tests: 11 new cases (170 prefix): inside cue -> start, gap -> nil, before first -> nil, after last -> nil, end-exclusive boundary -> nil, second cue -> its start, zero start is a real answer, wrong session -> nil, nan clock -> nil, counters untouched by the read, secondary slot nil when unselected. Existing cases (T/S rows and the two fixture packs) untouched.
- Run: swift build + swift run cue-output-tests: 157 PASS, 0 FAIL, exit 0 (baseline 146 PASS 0 FAIL; +11 new). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (gor-lane, outside the card's two-file limit).

Files: SubtitleCueOutput.swift (whole changed file), main.swift (whole changed test file, Sources/cue-output-tests/main.swift), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies under packets/dia-20261210-1150/in2-170/files/. Verification against them:
- PRODUCT file: the packet's SubtitleCueOutput.swift is byte-identical to the snapshot base v1 used, so the returned changed product file is exactly main-tip + this card's change. startSeconds is present on main's SubtitleCue.
- TEST file: main's cue-output-tests/main.swift carries a 66-line packet-fed-cue section (G-060c) the snapshot lacks. The returned main.swift is now the MAIN-TIP copy with this card's 11 cases appended (v1's file was the older snapshot copy; integrating it would have dropped main's section).
- Run v2 (run-v2.log): NOT RUN TO GREEN - the main-tip test file references SubtitlePacketSequencer, EmbeddedCueSession and EmbeddedCuePortChecks, which exist ONLY on gorav main (absent from the packet's attached files, the public snapshot d323efd5 and every bridge tree; the attached main-tip SubtitleCue.swift/SubtitleCueDelivery.swift were swapped into the hybrid and still the three symbols are missing). The build stops at those symbols, before any of this card's cases. Prerequisite: the gorav main tree (or the missing sources on the bridge). The v1 fully-green run on the snapshot base (157 PASS, 0 FAIL) is kept as run-snapshot.log; there the G-060c section does not exist. The card's product change compiles and passes in that run.
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.

## ROUND 123 REVISE (v3, supersedes v2)
Desk decision returns/DESK-DECISIONS-IN2-20261210-1245.md: in2-170 REVISE - "the v2 host must compile against the tree it ships with." Bridge tip 03ac1fe7, read 09:46 UTC.

- PRODUCT file: unchanged from v2 (main-tip SubtitleCueOutput.swift + this card's subStart read path; the packet copy is byte-identical to the snapshot base).
- HOST file: main.swift is the main-tip host with this card's 11 cases, and exactly one further change: the G-060c packet-fed-cue rows R3a, R3b, R3d, R3e, R3g, R3s and the EmbeddedCuePortChecks.run() call are replaced by explicit NOT_RUN lines, each naming its prerequisite (the SubtitlePacketSequencer / EmbeddedCueSession / EmbeddedCuePortChecks sources, present only on gorav main). Nothing else in the host differs from main tip; main-maintip-reference.swift.txt is the pristine main-tip host for diffing. JUDGMENT CALL (flagged): the rows are not deleted silently and not altered to pass - each prints NOT_RUN with its prerequisite into the log, so the run records the standing gap instead of hiding it. They still gate integration on gorav main, where the types exist and the rows can run for real.
- Run v3 (run-v3.log), EXECUTED on the hybrid tree (snapshot d323efd5 + the packet's main-tip files swapped in), Linux Swift 6.0.3: swift build --target cue-output-tests exit 0; swift run cue-output-tests: 157 PASS, 0 FAIL, exit 0, with the 7 NOT_RUN lines in the log. Inline-check arithmetic: 88 static check() calls, 85 executed (3 static calls sit in untaken else branches, the same delta as the snapshot host), +26 sidecar +46 cue-batch fixture rows = 157. All 11 card cases (170- prefix) present and passing; all main-tip rows that can run on a bridge-readable tree pass.
- NOT_RUN (unchanged standing): the six G-060c rows and EmbeddedCuePortChecks on any bridge-readable tree (prerequisite above); the card's done-when on gorav main b2521a2 itself (prerequisite: private repo access).

Files: SubtitleCueOutput.swift (whole changed product file), main.swift (whole changed host), run-v3.log (green run), run-v2.log (the non-compiling v2, kept as the revise cause), run-snapshot.log (v1 fully-green snapshot run), main-maintip-reference.swift.txt (pristine main-tip host for diff). Secret scan: clean; no private tree path.
