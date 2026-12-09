# 1ns-138 second reader: in2-101 (wrong-base diff fix)
EXECUTED: hash checks, patch/cmp forward and reverse for all seven diffs, prefix-strip cmps, tree cmps of my own, PASS-line counts. NOT_RUN: Swift, builds, tests.

## (a) The seven diffs, forward and reverse; edited minus prefixes
sha256sum -c: 0 non-OK. Bases = snapshots/2ddfc14e/archive/gor/Packages/gorav/Sources (cmp-verified identical to LATEST archive/gor for all nine files). For each of srt (SRTTests), ass (ASSTests), track (SubtitleTrackTests), ctl (SubtitleControllerTests), plan (SubtitlePlanTests), vtt (vtt-parser-tests/main.swift), cue (cue-output-tests/main.swift): forward patch cmp == the in2-95 edited file; reverse cmp == the original. Every edited file with all `nonisolated(unsafe) ` prefixes stripped cmp == its original (the originals contain no such prefix, so stripping is exactly the edit inverse). edited/cue/CueBatchFixtureRows.swift and SidecarFixtureRows.swift cmp == the originals: never edited. Hunk/added-line counts: srt 1/1, ass 1/1, track 1/1, ctl 2/2, plan 1/1, cue 6/13 - all as table (b) says. vtt: 2 hunks as stated, but 3 added lines (pass, fail, bigDoc), not 2; see (d1). Bodies of the six re-made diffs (after the two header lines) cmp == the in2-95 shipped bodies, as "body vs shipped: same" claims; the new headers use snapshot-relative a/ b/ paths. CONFIRMED.

## (b) Tree table, own cmp
EXECUTED. archive/gor (LATEST) vs LATEST/gorav: SRTTests, ASSTests, SubtitleTrackTests, vtt-parser-tests/main.swift, and all three cue-output-tests files are identical in both trees; SubtitleControllerTests.swift and SubtitlePlanTests.swift DIFFER. LATEST archive/gor == 2ddfc14e for all nine. Matches table (c) exactly: only ctl and plan are tree-dependent, and the in2-95 originals are the archive copies. CONFIRMED.

## (c) 22 and 44 vs 19 and 41
EXECUTED on the shipped outputs. gorav-ctl-plan/out-ctl_M0.txt: 22 lines starting PASS, trailer "subtitle-controller-tests: all pass"; out-plan_M0.txt: 44 PASS lines, trailer ALL_CHECKS_PASS. The in2-95 archive-tree outputs: ctl 19 PASS lines, plan 41. So LATEST/gorav has 22 and 44 against 19 and 41, exactly as claimed. M0 == M1 == M2 by cmp for both programs (all six runs pass; Swift 6 for these two NOT_RUN by the issuer, not checked here). CONFIRMED.

## (d) What the report does not say
1. Table (b) undercounts the vtt edit: the diff adds 3 lines (pass and fail in hunk 1, bigDoc in hunk 2), not 2. The hunk count (2) is right; both other columns for the other six diffs are right. in2-95's own text ("vtt-main = pass/fail/bigDoc vars") and 1ns-131 agree with 3.
2. "It showed 459 changed lines": not reproducible from the shipped cue-main.swift.diff. That file is 470 lines total; its +/- lines sum to 434 (290 added, 144 removed). 459 matches neither. The defect itself (wrong base tests/vtt/main.swift) is real and already established in 1ns-131 e1.
3. The correction is complete for the packaging defect: with cue.diff fixed, every in2-95 diff now has the right base, so the in2-95 claim "no assertion changed" is now backed by shipped evidence for all seven programs, not six.
4. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch, cmp, sed-strip and output reads. Second reader: 1ns-138. Max 70 lines.
