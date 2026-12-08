# REPORT 1ns-85 - second-reader review of in2-61 (F1 fix of EmbeddedCuePacket.swift)
Status: EXECUTED (checks a-g, read-only). Swift/macOS execution: NOT_RUN (review only).

## (a) SHA256SUMS
8/8 files OK, 0 failures.

## (b) PASS counts and log equality
log-swift5.txt: 76 PASS, 0 FAIL. log-swift6.txt: 76 PASS, 0 FAIL. README claims 76.
cmp: the two logs are byte-identical. Confirmed.

## (c) Patch application
patch of returns/in2-61/EmbeddedCuePacket.diff onto returns/in2-57/EmbeddedCuePacket.swift
succeeds; cmp of the result against returns/in2-61/EmbeddedCuePacket.swift: EQUAL.
Diff shape: one hunk (@@ -76,6 +76,8 @@), 2 added lines (comment + guard), 0 removed.
Confirmed, matches cmp-evidence.txt.

## (d) The added guard, per scenario (in2-61/EmbeddedCuePacket.swift)
Guard at :80 `guard fields.last == "text" else { return nil }` (comment :79), after
fields are resolved at :75-78 from the header Format line or the default fallback.
- Text last: guard passes; behaviour unchanged (tests a7, a8 PASS).
- Text in the middle: guard fails, parseASS returns nil, cues() returns [] via :41
  (tests a1, a1b).
- Text first: same path, [] (test a3).
- Header with no Format line: fallback :75-78 appends defaultEventsFormat (:34),
  which ends in Text; guard passes; unchanged.
- Empty header: headerText() :99-100 returns "[Events]\n" + the default Format for
  nil/empty data; a present-but-empty header takes the same :75-78 fallback. Either
  way Text is last; guard passes; unchanged.
- Case: the Format keyword match is lower-cased at :119; test a8 (all-caps fields)
  passes, so TEXT/Text/text all count.

## (e) Test-file diff against in2-60
Expected value changed in 3 cases: (a1) two checks (cue with text cut at the comma,
remainder in styleName) -> one check "in2-61 (a1)" expecting []; (a2) correct cue ->
[] (renamed "in2-61 (a1b)"); (a3) cue without style -> [] ("in2-61 (a3)").
(a4) result unchanged ([]) but the line is reworded.
Removed check lines: 5 (a1 x2, a2, a3, a4). Added check lines: 9 (a1, a1b, a3, a4,
a5-a9). Arithmetic: 72 - 5 + 9 = 76. HOLDS.
Genuinely new cases (5): a5 Text second of three, a6 Format without Text, a7
Text-last with other fields, a8 upper-case TEXT, a9 refusal leaves no partial events.

## (f) new-tests-vs-old-product.txt
TOTAL PASS 71 FAIL 5, as the README says. The 5 failing cases on the old product:
in2-61 (a1), (a1b), (a3), (a5), (a9). These are exactly the cases that pin the new
behaviour (refuse Text-not-last, and refusal leaves no partial events). Note: (a6)
also pins refusal but passes on the old product because a Format with no Text field
yields no cue there either; the 5 failures are exactly the cases whose expected
value differs between old and new product. So the tests do detect the fix.

## (g) Finding F2 (Text twice in the Format line): does it follow from the code?
YES, F2 follows. Guard :80 passes because fields.last IS "text". The values map
:87-93 (default branch :91) returns byName["text"] for every "text" entry, so the
payload text is written into BOTH Text fields of the synthetic Dialogue line (:94).
ASSParser splits a Dialogue row with maxSplits = fields - 1 (:79 comment), so only
the LAST field can hold commas; the first Text field is not last, so text with a
comma is cut at the first comma and ASSParser reads that first field. This is
pinned by tests d1 (EmbeddedCuePacketTests.swift:137: cue returned, text cut at
the comma) and d2 (:138: comma-free text gives the cue), unchanged and passing in
in2-61. The silent-wrong-content path exists as F2 describes. Not fixed in in2-61
(outside the card); the README offers goreda a one-line refusal option.

| check | claim | result |
| (a) hashes | 8/8 | EXECUTED, OK |
| (b) counts/logs | 76=76, byte-identical | EXECUTED, confirmed |
| (c) patch+cmp | equal, +2/-0 | EXECUTED, confirmed |
| (d) guard scenarios | 5 scenarios | EXECUTED, as README |
| (e) test diff | 72-5+9=76 | EXECUTED, holds |
| (f) old-product run | 71 PASS 5 FAIL | EXECUTED, confirmed |
| (g) F2 follows | yes | EXECUTED, confirmed (:80, :87-93, :94-95; d1/d2) |

Overall: in2-61 verifies clean. No discrepancies found.

secret scan: clean
