# in2-72 sidecar SRT: cue.index is a running counter (option B twin)
Changed whole file: SRTParser.swift, diff SRTParser.diff (+7/-4 lines; one code line, the rest the docstring). Base: returns/in2-69 SRTParser.swift, sha256 52d44fe89c9d... (verified equal), other files = the pinned snapshot files plus SubtitleCueDelivery.swift and in2-65 EmbeddedCuePacket.swift. Result sha256 is in SHA256SUMS. Bridge last read 2026-12-08 21:30 UTC, tip e355780c.

## (a) The 1ns-101 trace (EXECUTED, trace-unfixed.txt vs trace-fixed.txt)
Two blocks both numbered 7 (A 1-2 s, B 5-6 s) through SRTParser, SubtitleTrack.load, SubtitleController.selectPrimary and one SubtitleCueOutput, sampled at 1.5, 5.5, 7.0:
- unfixed: cue indices [7, 7]; 1.5 appeared(7, A); 5.5 NO event; 7.0 disappeared(7). B never appears.
- fixed: cue indices [1, 2]; 1.5 appeared(1, A); 5.5 disappeared(1) + appeared(2, B); 7.0 disappeared(2).
Overlapping repeat (A 1-4, B 3-6, both 7): unfixed A stays to the end (no event at 3.5), fixed B replaces A at 3.5. Tests c1-c4 and v1-v2.
## (b) Fix
`index = cues.count + 1` instead of `Int(lines[i])!`. The number line is still read and validated by isPositiveInt (badIndex and R7 missingBlockSeparator unchanged) and then not used. The file's own number is kept nowhere else: SubtitleCue has no other field (test n9, Mirror of the stored properties). The docstring boundary note is updated (it used to document the repeated-index deviation).
Normal file numbered 1..n: nothing changes (n1, n2). File numbered 5, 6, 7: indices become 1, 2, 3 (n3).
## (c) Tests (EXECUTED, Linux swiftc 6.0.3, Swift 6 and 5)
- New SRTRunningCounterTests.swift: 20 PASS, 0 FAIL, ALL PASS, logs identical in Swift 6 and 5. Shapes: the 1ns-101 trace, out-of-order numbering (3,1,2), cues out of time order, overlapping repeat, normal file, 5-6-7, huge number, bad number refusals, R7, CRLF+BOM, SubtitlePlan findings.
- On the unfixed file (in2-69 SRTParser): 7 PASS, 13 FAIL (c1, c2, c3, c4, o1, o2, v1, v2, n3, n4, n5, n10, p1); log-unfixed-product-*.
- Stay green on the fixed product: snapshot SRTTests ALL_CHECKS_PASS (Swift 5 mode; includes the p-series and prints no count), in2-69 SRTR7Tests 24 PASS, in2-69 schedule tests 24 PASS, in2-65 decoder tests 144 PASS (Swift 6 and 5).
## (d) Sidecar behaviour change
Which SRT sidecars change: any file whose numbers are not exactly 1, 2, 3, ... in file order (repeated numbers, a start other than 1, gaps, out-of-order numbering). All still load. What changes: cue.index values; the CueIdentity cueIndex that SubtitleCueOutput compares; and the plan contentID, because SubtitlePlanContentID hashes each cue's index. So the same cues numbered 5,6,7 and 1,2,3 now share one contentID (test n4), and a 5,6,7 file has a different contentID than before. Cues that shared a number no longer suppress each other's transitions. SubtitlePlan's duplicateCueIndices finding stays unreachable for parsed tracks, as its own comment says (test p1). Refusals are unchanged. Files numbered 1..n: no change.
Embedded SRT packets: the decoder already gives index 1 per packet; this card does not change it (the packet-side counter of option B is separate and not in this row).
## (e) Not touched: ASSParser, EmbeddedCuePacket, the schedule.
## Judgment calls for goreda
1. The contentID change for non-1..n files (a content-identity shift on upgrade for those sidecars).
2. The counter counts accepted blocks in file order; a refused block aborts the whole parse as before, so there is no gap.
3. Any private caller that used the file number as an id would see it change; the public snapshot has none (grep of the ten files).
## EXECUTED vs NOT_RUN
EXECUTED: everything above, Linux. NOT_RUN: macOS, Package build, the private gorav tree 58d81302, SubtitleSidecarSession and SubtitleControllerTests (not among the input files).
