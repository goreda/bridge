# in2-174 return: launch sub-visibility start state in the playback core
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-174/TASK.md. LEDGER row LAUNCH-sub-visibility (gor launch option --sub-visibility=no).

TREE: public bridge snapshot gorav-d323efd5 (both named files exist there; no deviation beyond the standing one - card base goreda/gorav main b2521a2 is private, cards forbid private trees, so the newest public gorav tree on the bridge is used and named).
TEST TARGET ADAPTATION (flagged): the card names Sources/core-seek-tests/main.swift; in this tree the core-seek-tests target holds CoreSeekTests.swift (no main.swift). That is the file changed. No Package.swift change.

EXECUTED on the snapshot tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVPlaybackCore/PlaybackCore.swift only. Added SubtitleVisibilityStart: the core-side start state for subtitle visibility. A session opened with subtitles hidden (init(subtitlesVisible: false), the --sub-visibility=no behaviour expressed without the mpv flag) reports hidden before the first cue; default open reports visible (mpv sub-visibility defaults to yes). report() returns exactly the start state - "no cue yet" never invents "shown". Pure value type: no cue, renderer or shell coupling.
- SCOPE NOTE (flagged): the core could express this WITHOUT the macOS-only shell, so the card's stop condition did not trigger. Wiring the state into the embedded session's cue output (SubtitleController/SubtitleCueOutput live in GorAVSubtitles, not a GorAVPlaybackCore dependency; the embedded session is GorAVEmbeddedShell, macOS-only) is outside the two-file limit and stays with the gor/shell lane.
- Tests: 4 new cases (174 prefix): hidden session reports hidden before the first cue, report stable on repeat, session id carried, default open shown. Existing 16 cases untouched.
- Run: swift build + swift run core-seek-tests: 20 PASS, 0 FAIL, FINAL pass=20 fail=0, exit 0 (baseline 16/0; the DIGEST fnv line changes with the added checks, determinism script compares back-to-back runs of the same build). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor/shell wiring (outside the card's two-file limit).

Files: PlaybackCore.swift (whole changed file), CoreSeekTests.swift (whole changed test file, Sources/core-seek-tests/CoreSeekTests.swift), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies under packets/dia-20261210-1150/in2-174/files/. Verification against them:
- PRODUCT file: main's PlaybackCore.swift is RESTRUCTURED versus the snapshot base v1 used (imports GorAVCore; SourceSession/PixelPayload/SourceFrame moved out of the file). Integrating v1's whole file would have clobbered that restructuring. The returned PlaybackCore.swift is now the MAIN-TIP copy with the SubtitleVisibilityStart struct inserted (same code, anchored before SyncMaster).
- TEST file: main's CoreSeekTests.swift is byte-identical to the snapshot base, so the returned test file (main-tip + this card's 4 cases) is unchanged from v1.
- Run v2 (run-v2.log): NOT RUN TO GREEN - main's PlaybackCore.swift references types that moved to main's GorAVCore (SourceSession and others), which no bridge-readable tree carries; the snapshot's sibling files (e.g. NativeFrameOwnership.swift) in turn expect the snapshot layout, so no hybrid compiles. Prerequisite: the gorav main tree (or main's GorAVCore on the bridge). The v1 fully-green run on the snapshot base (20 PASS, 0 FAIL, FINAL 20/0) is kept as run-snapshot.log; the struct is pure and additive there.
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
