# 1ns-146 second reader: in2-109 and in2-110. Lab: 1ns.
Bridge main 01f9bb3f. Public files only, no patch. EXECUTED on this box (Linux): sha, patch+cmp, log reads, greps. Swift NOT_RUN here.

## (a) sha256sum -c
EXECUTED: in2-109 4 of 4 OK; in2-110 36 of 36 OK. Zero failures.

## (b) in2-109 hunk forward and reverse
EXECUTED: patch -f -F0 -p1 on orig/SubtitleCue.swift. Forward cmp equal to after/SubtitleCue.swift; reverse cmp equal back to orig. One line replaced by one (line 4), comment-only: //-stripped orig and after are identical (diff empty). orig is cmp-equal to both snapshots/LATEST/gorav SubtitleCue.swift and in2-94/stack2 SubtitleCue.swift, so the hunk fits all three, as claimed. The claim "VTTParser.swift:201 builds SubtitleCue values" verifies: :201 appends SubtitleCue(index:startSeconds:endSeconds:lines:).

## (c) in2-110 id table
EXECUTED, log reads:
- E3b/run-ids.txt is byte-identical to E0/run-ids.txt (diff empty): SRT fd7ba76017ddb8c7, ASS 2f2766dbfbfafcaa equal E0, as claimed.
- run-p110.txt (E3b): V1 and V2 both 73c3e3819f799fb8 (V1 equals V2, as claimed); V0 3c06..., V3 955c6736acfdbcf5, V4 f2d19daa2da9d8d0, V5 f73c6b8e97b2cfb, all matching the report table. SRT/ASS plan cids match too.
- E3a/run-ids.txt: SRT 96d62f488dc0fa25, ASS 1af071cd2b7b54de, empty d7e4fcfa..., vtt-none 8a6235c9a3d8ed11: every id changed, as claimed.
- E0 vs E3b outputs identical for t83 (0 differences), plan, srt, ass and vtt runs (diffs empty); t89 42 PASS 0 FAIL in E3b. As claimed.

## (d) No test switches exhaustively over PlanFinding
EXECUTED: grep over snapshots/LATEST/gorav Sources finds PlanFinding only in GorAVSubtitles/SubtitlePlan.swift (declaration and docs). The one test reference (subtitle-tests/SubtitlePlanTests.swift:217) is an equality compare against [.duplicateCueIndices([7])], not a switch. Claim holds. Adding a case breaks no test.

## (e) What the reports do not say
1. in2-109: the lane labels L5/L6 are quoted but never defined or sourced in the report; the new text gives VTT no label (stated judgment call). The "future presenter hook" sentence that in2-105 explicitly left alone as ambiguous is still unchanged, and in2-109 does not say whether that open point is now decided or still open.
2. in2-110: DroppedSettingReport lives in the VTTParser namespace (log line: GorAVSubtitles.VTTParser.DroppedSettingReport) while the finding case is on SubtitlePlan.PlanFinding; the cross-type dependency is visible in the logs but never discussed.
3. in2-110 V3's input line lists "region-none" among the cue settings, yet the dropped names are line,size,align with no region entry; whether the region setting was parsed, ignored or named "none" is not explained.
4. in2-110 note 5's reason no build broke is only "no exhaustive switch"; it does not add that Equatable synthesis keeps the == uses (SubtitlePlanTests.swift:217) source-compatible anyway.
5. in2-110: E0's VTT id comes from ids.swift because the probe cannot build a Track without the field (note 4); so the E0 V0 number and the E3 V0 numbers come from two different probes. Stated, but the table mixes them without a marker.

## Result
All checkable claims in both reports verify. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
