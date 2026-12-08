# in2-62 EmbeddedCueDecoder: refuse an ASS Format that names Text twice (F2 of in2-61). Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 15:14 UTC (bridge tip b8878f22).

## Files
EmbeddedCuePacket.swift (whole), EmbeddedCuePacket.diff (against returns/in2-61), EmbeddedCuePacketTests.swift (whole), log-swift6.txt, log-swift5.txt, new-tests-vs-old-product.txt, cmp-evidence.txt, SHA256SUMS.

## The change (diff: 2 lines rewritten, 2 added and 2 removed, see EmbeddedCuePacket.diff)
In parseASS the guard `fields.last == "text"` becomes `fields.last == "text", fields.filter({ $0 == "text" }).count == 1`, and its comment line says why. Nothing else differs from returns/in2-61 (base verified byte-equal, cmp-evidence.txt). Names are compared lower-cased (ASSParser.splitFields), so TEXT, Text and text count as the same field.
Behaviour now: a Format in [Events] must end in Text and name it exactly once, else the ass decode returns []. No Format line in the header: standard fallback, unchanged. Text once and last: unchanged.

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, compiled as module GorAVSubtitles with EmbeddedCuePacket.swift)
83 checks, ALL PASS in both modes; logs byte identical. Count: 76 in in2-61, minus 3 replaced (d1, d2, d3) plus 10 new = 83. (d3, duplicate Start, is kept with the same expectation.)
New tests run on the in2-61 product file: 78 PASS, 5 FAIL (new-tests-vs-old-product.txt): d1, d2, d6, d6b, d7. The other new cases (d4, d4b, d5, d3, d8) pass on both, because the in2-61 rule already refuses Text-not-last, and Text-once-last is unchanged.
Fixtures INVENTED. Parser source read: snapshot source_commit 07091c9c; 58d81302 NOT_RUN.

## Cases whose expected value changed
| case | in2-61 expected | now |
| (d1) Text twice, Text last, comma in text | cue, lines ["Hello"], style Default | [] |
| (d2) Text twice, Text last, comma-free text | cue, lines ["Hello"] | [] |
New cases: d4 (Text twice, Text not last, comma), d4b (same, comma-free), d5 (Text once and last decodes with commas), d6 (TEXT twice), d6b (Text and text), d7 (Format of only Start, End, Text, Text), d8 (nil header fallback still decodes). Every other in2-57, in2-60 and in2-61 case is unchanged.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real packets. No Package.swift change, no stanza.
