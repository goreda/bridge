# 1ns-131 second reader: in2-95 (snapshot package tests on the stacks)
EXECUTED: hash checks, original-vs-snapshot cmp via reverse-applied diffs, edit-diff reads, M0/M1/M2 output compares, fixture-dir checks. NOT_RUN: Swift, builds, programs.

## (a) Test sources vs snapshot, edits
sha256sum -c: 0 non-OK. Reverse-applied each shipped diff to its edited file and cmp against the snapshot: srt, ass, track == snapshots/LATEST/gorav/Sources/subtitle-tests/ copies; ctl, plan == the LATEST archive/gor/Packages/gorav copies (the LATEST/gorav copies of those two files DIFFER from the archive ones, so the tree matters; see e2); cue/CueBatchFixtureRows.swift and cue/SidecarFixtureRows.swift == snapshot (their shipped diffs are 0 lines: no edits needed); vtt/main.swift == snapshot. cue/main.swift: edited file cmp-checked DIRECTLY against the snapshot cue-output-tests/main.swift: 13 hunks, every one `var` -> `nonisolated(unsafe) var`, no assertion changed (the shipped cue-main.swift.diff has a wrong base; see e1). Read all shipped diffs: srt, ass, track, ctl, plan, vtt-main touch only `static var failures` / top-level `var` lines, adding nonisolated(unsafe). No assertion changed in any program. CONFIRMED.

## (b) M1 and M2 equal M0
cmp of out/ files, all seven programs, both modes (S5 unedited, S6 edited): ass, srt, track, ctl, plan, vtt, cue each M0 == M1 == M2 byte-identical. CONFIRMED. Result lines: srt/track/plan/ass ALL_CHECKS_PASS exit 0; ctl "all pass"; vtt 13 PASS 1 FAIL exit 1; cue 74 PASS 2 FAIL exit 1. Line counts: track 24 PASS lines + trailer, ctl 19 + trailer, plan 41 + trailer, matching the report.

## (c) Environmental failures
/kits in the bridge contains only b7-transport-flake and n03-negstart-mismatch: kits/vtt-fixtures, kits/sidecar-fixtures, kits/cue-batch-fixtures are all absent. Where the programs read them: vtt main.swift "let dir = ProcessInfo.processInfo.environment[\"VTT_FIXTURES\"] ?? \"kits/vtt-fixtures\"" and on failure "check(false, \"fixtures dir readable\", dir)"; cue main.swift tail: "SidecarFixtureRows.run(packPath: \"kits/sidecar-fixtures/expected\")" and "CueBatchFixtureRows.run(packPath: \"kits/cue-batch-fixtures/expected\")". The out logs show exactly these: vtt "FAIL fixtures dir readable /tmp/work/in2-95/in2-95/nofixtures"; cue "ROW sidecar-fixtures/pack PINNED FAIL cannot list kits/sidecar-fixtures/expected" and "ROW cue-batch-fixtures/pack FAIL cannot list kits/cue-batch-fixtures/expected". Environmental, CONFIRMED.

## (d) What the seven programs cannot cover
- in2-86 (EmbeddedCuePacket counter): no program imports or reads EmbeddedCuePacket.swift. Uncovered.
- in2-89 H1/H2/H3 and in2-92 (lines:0): the vtt program's relevant checks are fixture-driven (expect.tsv manifest rows; ok-style-region-heads-exact.vtt tests exactly the STYLE-head behavior H1 changes; ok-settings-permutations.vtt covers settings), all NOT_RUN with the fixtures missing. The 13 inline checks that ran are limits and negative controls only. Uncovered here.
- in2-91 (issueCount, Int.max guard): no snapshot test references issueCount or extreme limits. Uncovered.
- in2-83 (sweep, cap): the small-list tests would catch a gross regression below the cap but cannot see cap, truncation or Int.max behavior.
- in2-67/68/70 (ASS), in2-69/72/74 (SRT), in2-80: the ass/srt/track/ctl/plan programs ran green and identical on M0/M1/M2, so whatever they assert is unchanged; srt and ass print only ALL_CHECKS_PASS, so which assertions exist is not visible from output alone (sources are in the return; coverage of the exact patched lines NOT verified here).
A fixture-driven run needs the three missing packs: kits/vtt-fixtures (expect.tsv with >= 30 rows plus the ok-*.vtt files main.swift re-reads), kits/sidecar-fixtures/expected and kits/cue-batch-fixtures/expected (the main.swift comment attributes them to arch-196s H0595, "wired in by integrator (INTEGRATION.md)"). None is in the bridge; they must come from the product test tree.

## (e) What the report does not say
1. diffs/cue-main.swift.diff has the WRONG BASE: it diffs tests/vtt/main.swift (the VTT program) against edited/cue/main.swift (the cue-output program), 470 lines, so as shipped it is not the edit diff for the cue program. The actual cue edits (verified by direct cmp) are 13 nonisolated(unsafe) hunks and nothing else, so the no-assertion-changed claim still holds; only the shipped diff file is wrong.
2. ctl and plan originals match the archive/gor tree, not LATEST/gorav (those two files differ between the trees); the report's "cmp-identical to snapshots/LATEST" is true only for the archive tree. srt/ass/track match the LATEST/gorav copies.
3. cue-CueBatchFixtureRows.swift.diff and cue-SidecarFixtureRows.swift.diff are empty (0 lines): no edits were needed there; not stated in the report.
4. The vtt FAIL line records the issuer's empty-dir run (VTT_FIXTURES=/tmp/work/.../nofixtures), consistent with "I ran with an empty dir".
5. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch, cmp and log reads. Second reader: 1ns-131. Max 90 lines.
