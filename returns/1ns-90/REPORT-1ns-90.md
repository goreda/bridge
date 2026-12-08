# REPORT 1ns-90 - second-reader review of in2-63 (F3 fix: last Format line governs)
Status: EXECUTED (checks a-g, read-only). Swift/macOS execution: NOT_RUN (review only).

## (a) SHA256SUMS: 10/10 files OK, 0 failures.
## (b) log-swift5.txt: 101 PASS, 0 FAIL; log-swift6.txt: 101 PASS, 0 FAIL; README
claims 101; cmp: the two logs are byte-identical. Confirmed.

## (c) patch of EmbeddedCuePacket.diff onto returns/in2-62/EmbeddedCuePacket.swift
succeeds; cmp against returns/in2-63/EmbeddedCuePacket.swift: EQUAL. Diff: one hunk
(@@ -113,13 +113,15 @@), +4/-2, all inside eventsFormatFields (a `found` variable,
a comment line, assign-instead-of-early-return, `return found`). Confirmed, matches
cmp-evidence.txt.

## (d) Does "last Format line governs" match ASSParser?
YES. Snapshot ASSParser.swift (sha256 4c16b99f... = in2-57 INPUT-SHA256S.txt): in
case "events", EVERY Format line runs `eventFields = splitFields(...)`
(ASSParser.swift:126-127) with no repetition guard, so each Format line replaces
the previous one and the last Format line before a Dialogue row governs it
(:132-134). A Format line outside [Events] never touches eventFields: under
"v4+ styles"/"v4 styles" it sets styleFields (:116-118); under any other section
the switch falls to `default: continue` (:140-141). in2-63's eventsFormatFields
(EmbeddedCuePacket.swift:114-125) now keeps the LAST [Events] Format line (`found`
:116, assigned :122, returned :125), matching the parser. Confirmed.

## (e) Test diff against in2-62
Removed check lines: 0. Added: 18 (e1, e1b, e2, e2b, e2c, e2d, e3, e4, e5, e5b,
e5c, e5d, e6, e6b, e7, e7b, e8, e9). Arithmetic: 83 + 18 = 101. HOLDS.
No in2-62 case edited or removed.

## (f) new-tests-vs-old-product.txt (against the in2-62 product file)
The file lists only the failing cases; its TOTAL line reads "TOTAL PASS 93 FAIL 8"
(there are no per-case PASS lines in this file shape). The 8 failures: in2-63 (e1),
(e1b), (e2c), (e2d), (e4), (e6), (e7b), (e9). These pin the new last-governs
behaviour: in each, the first and last Format line differ in a way that is
observable (correct cue vs swapped text/style, wrong cue vs [], or [] vs correct
cue). e2/e2b also pin it in intent but pass on the old product only because the
mis-mapped row trips a bad-timestamp throw ([] either way; the README calls this
luck, and the code reading agrees: parseDialogue throws badTimestamp,
ASSParser.swift:197). So the failing set is exactly the cases whose observable
result differs between first-governs and last-governs. The tests detect the fix.
(Erratum for my 1ns-85/87 logs: the in2-61/62 old-product files have the same
shape - failures plus a TOTAL line, no ^PASS lines; the 71/78 counts came from the
TOTAL lines. The verified counts in those reports stand.)

## (g) F4 and other header shapes (finding only, no fix)
F4 FOLLOWS from the code. The decoder appends the synthesized Dialogue row after
the whole header text (EmbeddedCuePacket.swift:94); ASSParser handles "dialogue:"
only under case "events" (ASSParser.swift:132) and ignores it in any other section
(:140-141). So when [Events] is not the last section of the header, the row lands
in the later section, is ignored, d.cues.count == 0 fails the guard at
EmbeddedCuePacket.swift:95, and cues() returns [] at :41: a good header decodes to
nothing, silently. Pinned by tests e5b/e5c. Confirmed as stated in the README.
One further shape found (FINDING, reported only, not fixed):
- A header Dialogue row with LEADING WHITESPACE survives the decoder's drop
  filter: :104 drops only lines whose lower-cased form starts exactly with
  "dialogue:" (no trim), while ASSParser trims before matching
  (ASSParser.swift:104, then :132). So a spaced " Dialogue:" row is parsed as a
  real cue, d.cues.count becomes 2, the :95 guard fails and the packet decodes to
  [] (or, if the row precedes any Format line, dialogueBeforeFormat at :133 throws
  to the same []). Silently empty for an otherwise good header.
Shapes that are CONSISTENT (no wrong or silently empty result): a Format line
after the first header Dialogue line (exact-prefix Dialogue rows are dropped at
:104, so the parser only sees the appended last row; last Format governs on both
sides), and a second [Events] section (decoder: `found` overwritten while
inEvents, :116-123; parser: eventFields overwritten on re-entering "events",
:107 with :126-131).

| check | claim | result |
| (a) hashes | 10/10 | EXECUTED, OK |
| (b) counts/logs | 101=101, byte-identical | EXECUTED, confirmed |
| (c) patch+cmp | equal, +4/-2 | EXECUTED, confirmed |
| (d) parser match | last governs | EXECUTED, confirmed (ASSParser.swift:126-127, :140-141) |
| (e) test diff | 83+18=101 | EXECUTED, holds |
| (f) old-product run | 93 PASS 8 FAIL | EXECUTED, confirmed (TOTAL line; failures pin the fix) |
| (g) F4 + shapes | finding | EXECUTED: F4 follows (:94, :132, :140-141, :95, :41); one new silently-empty shape (whitespace-prefixed header Dialogue) |

Overall: in2-63 verifies clean. F4 confirmed; one additional finding under (g),
reported not fixed.

secret scan: clean
