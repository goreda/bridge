# in2-61 EmbeddedCueDecoder: refuse an ASS Format whose Text is not last (F1 of in2-60). Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 14:56 UTC (bridge tip 75e79071).

## Files
EmbeddedCuePacket.swift (whole), EmbeddedCuePacket.diff (against returns/in2-57/EmbeddedCuePacket.swift), EmbeddedCuePacketTests.swift (whole), log-swift6.txt, log-swift5.txt, new-tests-vs-old-product.txt, cmp-evidence.txt, SHA256SUMS.

## The change (product file)
Two added lines in parseASS, after the Format line is read from the header (or the standard fallback is set):
`guard fields.last == "text" else { return nil }` plus a one-line comment. Nothing else in the file differs: diff has 2 added lines and 0 removed lines (EmbeddedCuePacket.diff, cmp-evidence.txt). Fallback Format (no Format line in the header) ends in Text, so it is unaffected. Text last behaves as before. Format keywords are lower-cased by ASSParser.splitFields, so TEXT/Text/text all count.
The rule looks at the Format line only, not at the payload: Text in the middle returns [] even when the payload text has no comma (that case happened to work before; it is now refused, as the card asks).

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, compiled as module GorAVSubtitles with EmbeddedCuePacket.swift)
76 checks, ALL PASS in both modes; logs byte identical. Count: 72 in in2-60, minus 5 replaced checks, plus 9 new = 76.
Check against the old product file: the new test file run on in2-57's EmbeddedCuePacket.swift gives 71 PASS and 5 FAIL (new-tests-vs-old-product.txt), so the tests do detect the fix.
Fixtures INVENTED. Source commit read for the parsers: 07091c9c (as in in2-57); 58d81302 NOT_RUN.

## Cases whose expected value changed (c)
| in2-60 case | old expected | new expected |
| (a1) Text in middle, comma text | one cue, lines ["Hello"], styleName "world\Nsecond line,Default" (2 checks) | [] (now "in2-61 (a1)") |
| (a2) Text in middle, comma-free text | correct cue, style Default | [] (now "in2-61 (a1b)") |
| (a3) Text first, comma-free text | cue, no style | [] (now "in2-61 (a3)") |
| (a4) Text first, comma text | [] | [] (result unchanged, name kept "in2-60 (a4)") |
New: (a5) Text second of three, (a6) Format without a Text field, (a7) Text-last Format with other fields, (a8) upper-case TEXT last, (a9) refusal leaves no partial events. All other in2-57 and in2-60 cases are unchanged and pass.

## Duplicate Text (d), what the code does
Format "Start, End, Style, Text, Text" has Text last, so the new rule does NOT refuse it and the behaviour is unchanged from in2-60: the decoder writes the payload text into both Text fields, ASSParser reads the FIRST Text field. Comma-free text gives the cue. Text with a comma gives a cue cut at the first comma (lines ["Hello"]), because the first Text field is not the last field and cannot hold commas. Tests d1, d2 are unchanged and still pin this; d3 (duplicate Start) is unchanged.
FINDING F2 (not fixed, outside the card): this leaves one silent-wrong-content path. A one-line option for goreda: refuse when "text" occurs more than once in the Format line (`fields.filter { $0 == "text" }.count == 1`). Not applied; decision is goreda's.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real packets.
