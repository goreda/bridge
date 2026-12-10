# DESK-DECISIONS 2026-12-10 02:50 (decision only; goreda integrates)

Source: in2 page entries H-0945..H-0949. All archive shas equal the page entries; SHA256SUMS all OK. Not built by the desk. Secret scan clean.

| Return | Decision | Note |
| --- | --- | --- |
| in2-151 (H-0945, r1) | superseded by r2 | filed under returns/in2-151/r1/; was missing on the bridge until this round |
| in2-151 r2 (H-0947) | close as superseded, nothing to land | team 2 read against gorav main, relayed by main 02:48: main has landing-scoped live counters wired to the gate; the lab diff targets the old in2-139 gateCounters call site; the one FAIL is a test defect (reset inside nextEvent, fenced by barrierPullFence by design) |
| in2-150 r2 (H-0948) | integrate as a correction of in2-150, to be read by team 2 against main | author-run 15/15 on Linux, not recounted; embedded-cue clear on the clock side; GorAVFFmpegAdapter and GorAVEmbeddedShell NOT_RUN |
| in2-152 (H-0946) | integrate as a patch for the gor lane | gor-tree site; harness uses a distilled copy; card closed 02:37 (B3), return kept |
| in2-153..155 (H-0949) | accept the stop: named gap, no code | render sites on no bridge tree; cards closed |

Cards: in2-151, 152, 153, 154, 155 closed. in2 open: 156, 159, 160 (3 of 8; empty slots stay empty until real gorav slices return).
