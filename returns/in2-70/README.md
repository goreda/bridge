# in2-70 ASSParser: repeated Text in the [Events] Format
Result file: ASSParser.swift, sha256 2f86b7e1a81e4eb8... (full hash in SHA256SUMS). Base ("combined file") = snapshot ASSParser.swift 4c16b99f with in2-67 FIXES.diff and in2-68 ASSParser.diff applied, sha256 225e91db... (EXECUTED: reproduced here, equals the desk figure; both orders of the two diffs gave the same file). EmbeddedCuePacket.swift = in2-67's. Bridge last read 2026-12-08 18:25 UTC, tip 33d46744.

## (a) Reproduction (EXECUTED, repro-old-product.txt)
`Format: Start, End, Text, Text` with `Dialogue: 0:00:01.00,0:00:02.00,hello, world,x`: the combined parser returns one cue 1.0-2.0 with lines ["hello"]. The row is split into 4 fields (start, end, "hello", " world,x"), the parser reads the FIRST Text column, and the last column (" world,x") is dropped without a record. The R2 guard (Text last) passes because the last column is Text.
## (b) Fix
New guard at the Dialogue row, right after the R2 guard: Text must be named exactly once, else `ParseError.missingEventsFormat(line:)` at the row's line. Same typed error as R2 because the cause is the same (a Format that cannot map a row to fields) and it adds no enum case, so no new risk for a private exhaustive switch. It runs at the row, like R2, so a file with a bad Format and no Dialogue row loads as before. Diff: ASSParser.diff (+2 lines). Names are compared as splitFields gives them (trimmed, lower-cased), so TEXT and text count as one name.
Start and End duplicates, checked: today `Start, Start, End, Text` and `Start, End, End, Text` parse, and the FIRST column of the name wins (the later column is ignored). I LEFT them unchanged. Reason: the in2-65/in2-60 decoder test d3 pins "duplicate Start field: cue returned (unchanged)", and the card says the 144 stay green. Parameter for goreda: a variant that also refuses duplicate Start and End is variant-start-end.diff / ASSParser.start-end-variant.swift. EXECUTED on that variant: exactly one decoder test fails, in2-60 d3 (157 PASS, 1 FAIL, variant-start-end-decoder-tests-swift6.txt), and my two "left as is" tests d2, d2b fail. Not applied; default unchanged. Duplicate Style or Name columns are also unchanged (first wins; the Style one is visible in the cue's styleName, test u5).
## (c) Tests (EXECUTED, Linux, swiftc 6.0.3, Swift 6 and 5)
- New: ASSParserDuplicateFormatTests.swift, new product 19 PASS, 0 FAIL, ALL PASS, logs identical in Swift 6 and 5.
- On the combined file WITHOUT my fix (old product): 12 PASS, 7 FAIL, ALL expected: d1, d1b, d1c, d1d, d2c, u8, s1 (log-old-product-dup-*). 
- Stay green on the new product (and on the old): in2-65/in2-67 decoder tests 158 PASS (the in2-65 144 plus 14), in2-67 ASS text tests 28 PASS, in2-68 tests 74 PASS, snapshot ASSTests ALL_CHECKS_PASS (Swift 5 mode only, as that file needs; it prints no count).
## (d) Sidecar behaviour change
Refused afterwards (load before): an .ass whose governing [Events] Format names Text more than once, with at least one Dialogue row. Example (test s1, repro file): `[Events]` / `Format: Start, End, Text, Text` / `Dialogue: 0:00:01.00,0:00:02.00,hello, world,x`. Before: SubtitleTrack.load gave a cue "hello". After: missingEventsFormat(line: 3). It applies even when no text has a comma. Files with the standard Format are unchanged (s2). The embedded-packet decoder already refused repeated Text (in2-62 guard, EmbeddedCuePacket.swift:84), so only the raw parser/sidecar path changes.
## (e) Not touched: R3, R7, R8.
## Judgment calls for goreda
1. Start/End duplicates left as is (see (b)); variant provided.
2. The check runs at the first Dialogue row, like R2, not at the Format line.
3. Reused missingEventsFormat instead of a new case.
## EXECUTED vs NOT_RUN
EXECUTED: all above on Linux swiftc 6.0.3 with the ten snapshot files (the snapshot SRTParser, SubtitleSchedule and others, not the in2-69 changes). NOT_RUN: macOS, Package build, the private gorav tree 58d81302 and the product decoder there, SubtitleControllerTests.
