# 1ns-144 second reader: in2-107 options table. Lab: 1ns.
Bridge main 20d9bbb7. Public files only. No patch to any product file. EXECUTED on this box (Linux): sha, source reads of snapshots/LATEST/gorav, spec reads, log reads. Swift NOT_RUN here.

## (a) sha256sum -c on returns/in2-107
EXECUTED: 127 of 127 OK, zero failures.

## (b) file:line claims (snapshots/LATEST/gorav/Sources/GorAVSubtitles)
EXECUTED:
- SubtitlePlan.swift:160-190 contentID: the hash feeds PlayRes presence and per-axis values (:162-163), cue index, ms times, styleName with nil/"" distinct (:166-171), lines, styles, and findings (unsupportedOverrides, skippedStyles, :180-190). No settings, no regions anywhere in the function. Claim holds.
- activeCue: SubtitleSchedule.swift:42-48, strictly-greater replacement, so the latest-starting cue wins and overlapping cues collapse to one. Claim holds; SubtitlePlan.swift:305-350 (Q4, tie = first in track order) agrees.
- CueOutputEvent.appeared carries the cue: SubtitleCueOutput.swift:13 appeared(slot:, identity:, cue: SubtitleCue). Claim holds.
- Bonus count: the snapshot itself has exactly 48 SubtitleCue( construction sites (grep), matching the report's number.

## (c) SRT and ASS ids in E1b and E2b (archive logs)
EXECUTED:
- E0 baseline: srt fd7ba76017ddb8c7, ass 2f2766dbfbfafcaa.
- E1b/run-ids.txt: srt and ass byte-identical to E0; vtt ids change only when settings exist (none keeps 3c06d188688acc2b, align-start 9dc8bb4d..., EQ none==align-start false). As claimed.
- E2b/run-ids.txt: whole file byte-identical to E0 (diff empty). SRT/ASS equal, as claimed.
- E1c: srt 44c8d7f06104ca8f, ass 523fdda9de2b24de, matching the claimed prefixes; every id changes, as claimed.
- t89: 42 PASS 0 FAIL and t83: runs=41000 differences=0 in E0, E1b and E2b. plan/ctl/track PASS counts 44/22/24 in all three rows. As claimed.

## (d) Loss table vs the spec text (returns/in2-88/webvtt-index.bs)
EXECUTED, all six settings exist with the claimed semantics: vertical rl/lr (:2051), line with offset and optional alignment (:2065), position (:2114), size percentage (:2145), align start/center/end/left/right (:2159), region:id cue setting (:2173); REGION block carries width, lines, region anchor (:1386), viewport anchor (:1393), scroll:up (:1407).
Presenter side of the loss column: centre-aligned labels verify (GorAVMetalPresenter/core/MetalPresenter.swift:52 label.alignment = .center). ONE DEFECT: the loss table names "presenter setSubtitlePosition" for the dropped line setting; that symbol does not exist anywhere in the LATEST/gorav tree (grep, zero hits). The substance (the cue falls back to the viewer's one global position) is plausible but has no code anchor in the public snapshot.

## (e) What the report does not say
1. The setSubtitlePosition defect above.
2. E2b's hex claims for a non-empty table (51dbdb26.../e1335e2f.../f3a63b4f...) come from run-e2bcheck.txt, a synthetic hand-built table check. In run-ids.txt the E2b vtt ids are UNCHANGED (3c06...) because no .vtt route exists in Track.load; the report says the route does not exist but does not flag that its own E2b ids row therefore shows nothing.
3. "11 Track( sites" is about the throwaway module copies, which are not in the archive; the snapshot's track type is SubtitleTrack.Track (SubtitleTrack.swift:14) and the count cannot be re-checked from the packet.
4. The E2 row's "presenter and consumer need a new lookup or changed API" is read, NOT_RUN (says so); E1's "travels without an API change" is likewise read-only.
5. in2-89's 5 cueInfo-reading test lines are cited but not line-numbered; an option moving data out of cueInfo is flagged but not prototyped.
6. Prototype hash used String(describing:) as a stand-in; the hex ids are measurement values, not a proposed design (says so, kept here for the reader).

## Result
Every checkable claim verifies except one wording defect (setSubtitlePosition). No other defect found. NOT_RUN: Swift compile, Darwin, the presenter, any product tree.
