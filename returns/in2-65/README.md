# in2-65 EmbeddedCueDecoder: header Dialogue row with leading whitespace (F6 of 1ns-90). Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 16:48 UTC (bridge tip a7e4a462).

## (a) F6 confirmed (EXECUTED, Linux swiftc 6.0.3)
On the in2-64 product, a header "[Events]" + Format + one Dialogue row, with a good packet: plain row gives 1 event, the same row with a leading space gives 0, with a leading tab gives 0 (F6-probe-output.txt, F6-probe-main.swift). The 15 new tests also fail on it as listed in (d). Cause: the filter in headerText tests lowercased hasPrefix("dialogue:") on the untrimmed line, so an indented row stays in the header, ASSParser reads it as a second cue, and the decoder's "exactly one cue" check returns [].

## (b) ASSParser rule and the change
ASSParser.swift line 104: each line is trimmed with trimmingCharacters(in: .whitespaces) (Foundation CharacterSet.whitespaces: space, tab, and other Unicode space separators such as U+00A0; not newline), then lines starting ";" are skipped, then the lower-cased line is tested for "dialogue:" (line 132) and "comment:" (line 137). Lines are split on \n after \r\n and \r are normalised, as the decoder already does.
Change: one line in EmbeddedCuePacket.swift headerText, the filter now trims .whitespaces before the lower-cased "dialogue:" test. No new helper, file or module. Diff against in2-64: EmbeddedCuePacket.diff, +2 -2 lines (one is a comment).
Not changed: a ";" comment line, Comment rows, and lines that merely start like Dialogue ("Dialogues:") are kept as before (g7, g7b, g8).
Note: a ";"-prefixed line containing "Dialogue:" later in the line is untouched, as in ASSParser.

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, compiled as module GorAVSubtitles with EmbeddedCuePacket.swift)
(c) 144 checks, ALL PASS in both modes, logs byte identical. 129 from in2-64 (all unchanged, same names, no expectation changed) plus 15 new: g1 leading space, g2 leading tab, g3 upper-case DIALOGUE with spaces, g3b mixed case, g3c leading U+00A0, g4 plain Dialogue before the Format line in Events, g4b the same indented, g5 indented row in Events in the middle, g5b indented row in a Fonts section, g6 CRLF header, g6b no final newline, g7 and g7b indented Comment rows (untouched, packet still fine), g8 "Dialogues:" not a Dialogue row, g9 pts and duration pass-through. INVENTED fixtures.

## (d) New tests against the in2-64 product
new-tests-vs-old-product.txt: 135 PASS, 9 FAIL, no traps: g1, g2, g3, g3c, g4b, g5, g6, g6b, g9. The other six new checks (g3b, g4, g5b, g7, g7b, g8) also pass on the old product, they pin behaviour that must not change.

## (e) Differential (EXECUTED)
differential-main.swift (same program as in2-64): 1536 header shapes, in2-64 product against in2-65 product. differential-old-product.txt and differential-new-product.txt are byte-identical, and equal to the in2-64 output file. This program has no indented Dialogue rows, so the one change is covered by g1 to g9, not by the differential.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real Matroska ASS headers. No Package.swift change, no stanza.
