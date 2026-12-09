# REPORT in2-84 (measurement: identity of embedded cue packets, SRT / ASS, F2 of in2-81). Findings only, nothing applied.
Bridge last read: 2026-12-09 01:39 UTC, tip 6be43592 (round 65).
Base: the 10 stage-3 files; EmbeddedCuePacket.swift is cmp-equal to returns/in2-67/EmbeddedCuePacket.swift (it is not in snapshots/LATEST, so this is the lab's own latest copy). Hashes: INPUT-SHA256S.txt. Linux, Swift 6.0.3, modes 6 and 5.

## Result in one line  EXECUTED
Every packet of every codec gets CueIdentity (trackContentID, 1). The decoder wraps each packet in a one-cue document, so the parser's running index is always 1 (EmbeddedCuePacket.swift:43 and :46: `cueIndex: out.index`, with out.index copied from cue.index). SRT, ASS and WebVTT behave the same. ASS ignores Layer, ReadOrder and Style for identity (ass-17, 18, 19). 1000 successive packets give 1 distinct identity (srt-25). A parsed file through SubtitleCueOutput gives distinct identities (file-26, contrast).

## (a)(b) Probes: 58 rows, probes84.swift, out/probes-swift{6,5}.txt, byte-identical in both modes  EXECUTED
Per codec (srt-, ass-, vtt- rows 01-16; the table is the same for all three):
| row | scenario | what a consumer keyed on CueIdentity does |
| 02, 03 | next packet, or same text twice in a row | same identity; consumer shows the new cue, correct (04, 08) |
| 05 | A expires, then B appears | correct, shows B |
| 06 | B replaced A, then A's late disappear arrives | HIDES B (WRONG-HIDES) |
| 07 | B replaced A, disappear for B | hides, correct |
| 09 | same text after an end: A at 1, A at 5 shown, expiry for the 1.0 cue arrives | HIDES the 5.0 cue (WRONG-HIDES) |
| 10 | two packets with the same start, same slot | keeps only the second, the first is LOST (WRONG-LOST; slot rule, not identity) |
| 11 | seek, A decoded again, pre-seek (generation 0) disappear arrives | rejected by the generation fence, correct |
| 12 | seek, A decoded again, an expiry for the pre-seek copy arrives tagged with the NEW generation | HIDES A (WRONG-HIDES) |
| 13 | another trackContentID | separate, correct |
| 14 | slot split (same ids in primary and secondary) | slot fence works, correct |
| 15, 16 | NaN or infinite pts, duration 0 or inf, empty payload | no event, correct (ASS whitespace-only also no event) |
ASS only: ass-17 layer 0 vs 5 same identity; ass-18 ReadOrder 7 vs 8 same identity; ass-19 Style Sign vs Default same identity (styleName differs in the cue, identity does not); ass-20 commas in Text kept; ass-21 two lines in one packet gives no event; ass-22 override tags stripped in text; ass-23 too few fields gives no event; ass-24 with a real stream header: identity (9,1) both packets.

## (c) Which rows an ordinary file reaches
- Reached by any embedded stream, no special input: rows 02, 03 (identity always equal), ass-17, 18, 19, srt-25. Whether it matters depends on the next point.
- Rows 06, 09, 12 need a disappear event for an identity that arrives after a newer cue with the same identity is shown. The decoder never emits disappear, and the public module has no caller that emits one for embedded cues (grep: disappeared appears only in SubtitleCueOutput, SubtitleCueDelivery and tests). So I cannot say whether an ordinary file reaches them: it depends on the session's expiry code, which is not in the public snapshot (NOT_RUN, UNKNOWN). Back-to-back cues (B starting at A's end) are the case that would hit 06 and 09 if expiry runs after the next packet.
- Row 10 (same start): reached by ordinary ASS files with simultaneous events (I cannot know how common from public data; no corpus run). The fix is not identity but slot choice.
- Row 12: only with a same-generation stale expiry, hand-built unless the session mislabels generations.
- Hand-built only: row 13 and 14 inputs (they pass).

## (d) Proposed diff, NOT applied (PROPOSED-NOT-APPLIED.diff, 2 lines)
`cues(payload:pts:duration:index: Int = 1)` and `SubtitleCue(index: index, ...)` at :43. The caller (session) passes a running packet counter. Default 1 keeps today's behaviour.
EXECUTED on a COPY of the module only (probesfix.swift, out/proposed-diff-probes-*): with a counter, rows 06 and 09 give the correct cue for srt, ass and vtt; 1000 packets give 1000 distinct identities; the default index keeps (id, 1). Not tested: row 12 with the counter, row 10 (slot rule unchanged), and any session code (not public).

## Judgment calls
- Verdicts assume the consumer is the public SubtitleCueConsumer, keyed as written.
- Rows 06, 09, 12 use disappear events I built; they show the consumer's reaction, not that the app sends them.
- Counter ownership (decoder vs session) is goreda's decision; the parameter keeps the decoder a struct.

## NOT_RUN
Darwin, the real embedded session and its expiry logic, a real MKV corpus, SRT/ASS packets with ReadOrder gaps in a real stream.
Files: probes84.swift, probesfix.swift (whole), out/*, PROPOSED-NOT-APPLIED.diff, src/, INPUT-SHA256S.txt, SHA256SUMS.
