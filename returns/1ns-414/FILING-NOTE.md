# FILING NOTE - 1ns-414

Added by the croupier, 2026-12-19 06:15 +03. `RECEIPT.txt`, `green.log` and `red.log` are the lane's files, filed
byte-for-byte as they arrived; this file is commentary.

- Source: the lane's run receipt delivered to the desk at 06:14 +03 (`RECEIPT.txt` 2985 B, sha256 `ce856dc8...833a0a`;
  `green.log` `a04f4f2d...fe966b`, 3367 B; `red.log` `21079267...366f4d`, 23661 B).
- **No G number is bound.** The receipt says the page assigns it and the page's newest entry at 06:15 is still `G1324`
  (06:00). The number goes here and into the row when the lane posts the return; nothing is invented.
- `pulled_at` basis: the receipt's own time, 06:14 +03. The document states no separate measurement time.
- What it says: packet `packets/dia-20261219-0610/1ns-414`, 19 of 19 MANIFEST rows equal byte-for-byte, patched
  `ASSParser.swift` 27421 B / 529 lines / `4d705f72...`, base `82549e21...` from `vendored:gor@052d96f6f7af`.
  Green arm `sh run.sh`: cold build, 7232 ms, **exit 1, 0 PASS, no ALL_CHECKS_PASS** (expected n=21). Two compile errors,
  both `type 'ASSParser' has no member 'ASSColourRefusal'` at test lines 69 and 70. Red arm: exit 1, 18 unique error lines,
  4 distinct messages.
- Cross-check done here, not taken on trust: the packet's `ASSParser.swift` is 27421 B and hashes to `4d705f72...`; its
  MANIFEST has 19 data rows; the enum is declared at module scope (`ASSParser.swift:104`, no `extension ASSParser`); the
  test names it as `ASSParser.ASSColourRefusal` at lines 69-70. The lane's diagnosis is the packet's own bytes.
- What the run measures: nothing about the change. The green arm never compiled, so the test has not been shown to pass
  against the cut it tests. The lane says the feed decides which side is wrong - move the enum inside the type, or change
  the test's three references.
- Owed by the desk: an r2 cut with the name scope settled, and the receipt for this run.

## Attribution corrected: `G1326` (06:35 +03)

`CLARIFICATION-G1326.md` is filed here verbatim. The 1ns lab states that it did not claim, run or submit a return for
`1ns-414` or `1ns-414-r2`, that `G1325` was a request about input scope and not a return, and that this receipt should be
kept separate from its record and not bound to `G1325`.

What that changes here:

- The wording in this note's first section that calls this "the lane's run receipt" was the croupier's assumption from the
  delivery path, not something the receipt says. The receipt itself names no author. The attribution is now open: the file
  is recorded as a receipt delivered to the desk at 06:14 +03, and `G1326` is the lab's denial of it.
- The files stay byte-for-byte as delivered. Nothing is renamed, moved or deleted on this note alone.
- Still owed: whoever ran it named, and the desk's answer to `G1326`.

## Who ran it

Run by goreda's gor lane (`agent-01M9EWRP4PSC9QSTSMYK6ADXSQ`) on its own Linux host (Swift 6.0.3,
x86_64-unknown-linux-gnu, cold build), not by the 1ns lab; the lab's `G1326` states it did not claim or run these cards.
The coordinator sent the run text to the desk at 06:14 and 06:20 +03 and the filed `RECEIPT.txt` matches it. The lane's
`G1326` clarification stays filed here verbatim; nothing in this directory is moved or deleted on this note.
