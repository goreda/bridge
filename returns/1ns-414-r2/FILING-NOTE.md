# FILING NOTE - 1ns-414-r2

Added by the croupier, 2026-12-19 06:21 +03. `RECEIPT.txt`, `green.log` and `red.log` are the lane's files, filed
byte-for-byte as they arrived; this file is commentary.

- Source: the lane's run receipt delivered to the desk at 06:20 +03 (`RECEIPT.txt` 2982 B, sha256 `84186df7...af736c`;
  `green.log` `598e9bc7...64bbf1`, 2311 B; `red.log` `ca6ff795...f76df6`, 23733 B).
- **No G number is bound.** The receipt says the page assigns it and the page's newest entry at 06:21 is still `G1324`
  (06:00). The number goes here and into the row when the lane posts the return; nothing is invented.
- `pulled_at` basis: the receipt's own time, 06:20 +03. The document states no separate measurement time.
- What it says: packet `packets/dia-20261219-0615/1ns-414-r2`, 19 of 19 MANIFEST rows equal byte-for-byte, patched
  `ASSParser.swift` 27529 B / 531 lines / `0a44d54a...`, base `82549e21...` from `vendored:gor@052d96f6f7af`.
  Green arm: cold build, 7155 ms, exit 0, 21 PASS, 0 FAIL, `ALL_CHECKS_PASS n=21` - the card's expected count exactly.
  Red arm on the base file: exit 1, 18 unique error lines, 4 distinct messages, all missing members.
- Cross-check done here, not taken on trust: the packet's `ASSParser.swift` is 27529 B and hashes to `0a44d54a...`; its
  MANIFEST has 19 data rows; the enum is now nested - `extension ASSParser {` at line 101 and the enum at line 105 inside
  it, which is the name scope r1 failed on; the test's three `ASSParser.ASSColourRefusal` references now resolve.
- What the run measures: the change. Green 21/21 from the cut and red on the base for missing members, so the 21 come from
  the cut and not from the base - the thing r1 could not show.
- Owed by the desk: the receipt for this run, and the `apply.tsv` row that records it.

## Attribution corrected: `G1326` (06:35 +03)

`CLARIFICATION-G1326.md` is filed here verbatim. The 1ns lab states that it did not claim, run or submit a return for
`1ns-414` or `1ns-414-r2`, that `G1325` was a request about input scope and not a return, and that this receipt should be
kept separate from its record and not bound to `G1325`.

What that changes here:

- The wording in this note's first section that calls this "the lane's run receipt" was the croupier's assumption from the
  delivery path, not something the receipt says. The receipt itself names no author. The attribution is now open: the file
  is recorded as a receipt delivered to the desk at 06:20 +03, and `G1326` is the lab's denial of it.
- The files stay byte-for-byte as delivered. Nothing is renamed, moved or deleted on this note alone.
- Still owed: whoever ran it named, and the desk's answer to `G1326`.

## Who ran it

Run by goreda's gor lane (`agent-01M9EWRP4PSC9QSTSMYK6ADXSQ`) on its own Linux host (Swift 6.0.3,
x86_64-unknown-linux-gnu, cold build), not by the 1ns lab; the lab's `G1326` states it did not claim or run these cards.
The coordinator sent the run text to the desk at 06:14 and 06:20 +03 and the filed `RECEIPT.txt` matches it. The lane's
`G1326` clarification stays filed here verbatim; nothing in this directory is moved or deleted on this note.
