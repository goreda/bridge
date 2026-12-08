# REPORT 1ns-87 - second-reader review of in2-62 (F2 fix of EmbeddedCuePacket.swift)
Status: EXECUTED (checks a-g, read-only). Swift/macOS execution: NOT_RUN (review only).

## (a) SHA256SUMS: 8/8 files OK, 0 failures.
## (b) log-swift5.txt: 83 PASS, 0 FAIL; log-swift6.txt: 83 PASS, 0 FAIL; README claims
83; cmp: the two logs are byte-identical. Confirmed.

## (c) patch of EmbeddedCuePacket.diff onto returns/in2-61/EmbeddedCuePacket.swift
succeeds; cmp against returns/in2-62/EmbeddedCuePacket.swift: EQUAL. Diff: one hunk
(@@ -76,8 +76,8 @@), 2 removed (old comment, old guard), 2 added (new comment, new
guard). Confirmed, matches cmp-evidence.txt.

## (d) The guard, per scenario (in2-62/EmbeddedCuePacket.swift)
Guard at :80: `guard fields.last == "text", fields.filter({ $0 == "text" }).count == 1
else { return nil }` (comment :79). Fields resolved at :75-78 (first [Events] Format
line via eventsFormatFields :114-123, else the default fallback :34). Field names are
trimmed and lower-cased by ASSParser.splitFields (ASSParser.swift:154-156).
- Text once and last: passes; behaviour unchanged (test d5).
- Text twice and last: count == 2, refused; cues() returns [] via :41 (d1, d2).
- Text twice not last, or once not last: first clause fails, refused (d4, d4b;
  a1, a1b, a3, a5 of in2-61).
- Format with no Text: last != "text", refused (a6); ASSParser would also throw
  missingEventsFormat (ASSParser.swift:128-130).
- "TEXT" and "text" mixed: splitFields lower-cases, count == 2, refused (d6, d6b).
- No Format line, or empty header: fallback :75-78 / headerText() :99-100 supply the
  default Format, which ends in Text exactly once; passes; unchanged (d8).

## (e) Test diff against in2-61
Removed check lines (3): in2-60 (d1), (d2), (d3). Added (10): in2-62 (d1), (d2),
(d4), (d4b), (d5), (d6), (d6b), (d7), (d8), plus in2-60 (d3) reworded "(unchanged)".
Expected value changed in 2 cases: (d1), (d2): cue (text possibly cut at the comma)
-> []. (d3) keeps its expectation. Arithmetic: 76 - 3 + 10 = 83. HOLDS.
Genuinely new cases (7): d4, d4b, d5, d6, d6b, d7, d8.

## (f) new-tests-vs-old-product.txt (against the in2-61 product file)
TOTAL PASS 78 FAIL 5, as the README says. Failing: in2-62 (d1), (d2), (d6), (d6b),
(d7) - exactly the cases pinning the new refusal (Text named twice, any casing, Text
last). (d4)/(d4b) also pin refusal but pass on the old product because in2-61 already
refuses Text-not-last; (d5), (d3), (d8) describe unchanged behaviour. The 5 failures
are exactly the cases whose expected value differs between the two product files, so
the tests detect the fix.

## (g) Other Format shapes: finding (not a fix)
FINDING: a second [Events] Format line can still cut text silently.
eventsFormatFields returns the FIRST Format line in [Events]
(EmbeddedCuePacket.swift:114-121) and the guard (:80) and values map (:87-93) use
that first Format, but ASSParser.parse overwrites eventFields on EVERY Format line
(ASSParser.swift:126-127, no repetition guard), and the synthesized Dialogue row is
appended after the whole header (:94), so the parser uses the LAST Format. With two
[Events] Format lines where the first passes the guard but the second keeps
start/end positions while moving Text off the end, parseDialogue splits per the
second Format (ASSParser.swift:194), reads the first "text" index (:196), and the
payload text is cut at the first comma, the tail landing in another field; the cue
is returned: silent wrong content. (If the second Format breaks timestamps or field
count, parse throws and :95 yields [], the safe direction.) For goreda; not fixed.
The card's two example shapes do NOT cut: a field name with a trailing space is
trimmed and lower-cased by splitFields (ASSParser.swift:154-156) and counts as
"text" on both sides; an empty Format field ("Start, End, , Text") passes the guard
and stays aligned because both sides map the empty name to an empty value
(decoder :91, parser field() :196), so text is preserved.
Confirmed in passing (F1/F2 premises): the parser reads the FIRST text field
(:196) and splits Dialogue rows with maxSplits = fields.count - 1 (:194).
Snapshot ASSParser.swift sha256 4c16b99f... matches in2-57 INPUT-SHA256S.txt.

| check | claim | result |
| (a) hashes | 8/8 | EXECUTED, OK |
| (b) counts/logs | 83=83, byte-identical | EXECUTED, confirmed |
| (c) patch+cmp | equal, +2/-2 | EXECUTED, confirmed |
| (d) guard scenarios | 8 scenarios | EXECUTED, as README |
| (e) test diff | 76-3+10=83 | EXECUTED, holds |
| (f) old-product run | 78 PASS 5 FAIL | EXECUTED, confirmed |
| (g) other shapes | finding | EXECUTED: two-Format shape still cuts silently |

Overall: in2-62 verifies clean. One new finding under (g), reported not fixed.

secret scan: clean
