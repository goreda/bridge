# in2-66 defect hunt in the public subtitle parsers. Lab: in2. Tests and evidence only; no product file changed.
LAB-BOARD last read: 2026-12-08 17:20 UTC (bridge tip b8be5610). Taken under the standing queue approval, no repo writes.

Start with DEFECTS.md: section 1 lists 8 reproduced findings (R1 to R8), section 2 candidates not reproduced, section 3 one row per shape that behaves correctly.

EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, verified 9 of 9, plus SubtitleCueDelivery.swift for the consumer probe, sha in TENTH-INPUT-SHA256.txt, plus returns/in2-65/EmbeddedCuePacket.swift):
- probes-main.swift: 123 probes (SRT 40, ASS 50, decoder 30, consumer 3). Outputs probe-output-swift6.txt and probe-output-swift5.txt are identical apart from timings. No crash, no trap, no hang in any probe.
- probe2-schedule-main.swift with hostile-1MB.srt (sha256 fed5ad17..., 25,926 minimal cues): outputs for an unoptimised and a -O build.
- Proposed fixes (R1, R2, R4), NOT applied: PROPOSED-FIXES.diff, 4 lines changed. With them applied to a variant build the 144 in2-65 tests give ALL PASS in Swift 6 and 5, and probe-output-with-proposed-fixes-swift6.txt changes only the rows A10, A13 to A16, A50 (error name changes from badDialogueFieldCount to missingEventsFormat), D01, D09.

Findings in one line each (details, expected and observed in DEFECTS.md):
- R1 `\h` at the edge of ASS text is trimmed away (ASSParser.swift:277); `\h` alone and `{\an8}\h` are refused. Fix offered.
- R2 ASS Format with Text not last cuts the cue text at the first comma and fills Style with the rest, no error (ASSParser.swift:194). Fix offered.
- R3 every embedded packet gets cue identity (track, 1); a late `disappeared` of an older cue clears a newer one in SubtitleCueConsumer. Needs a goreda decision on how the wiring numbers cues.
- R4 pts + duration can overflow to an infinite end. Fix offered.
- R5, R6, R7, R8: fontsize nan/inf/negative/hex accepted; PlayRes "1920.0" gives nil; SRT without a blank separator merges blocks; SubtitleSchedule is quadratic (0.33 s for a 1 MB file with -O, 33.6 s unoptimised).

Judgment calls for goreda: the R1 diff trims only space and tab (other Unicode spaces at the edge of the text are now kept); the R2 check sits on the Dialogue row, not on the Format line, because a Format-line check breaks pinned in2-63 tests e4 and e6.

NOT_RUN: macOS, Package build, the real gorav tree 58d81302, real Matroska ASS headers or packets, libass (so A20 is not compared with a renderer), the WebVTT spec text (D20), the wiring that emits `disappeared` (R3).
