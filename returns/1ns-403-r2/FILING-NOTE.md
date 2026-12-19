# FILING NOTE - 1ns-403-r2

Added by the croupier, 2026-12-19 05:55 +03. `RETURN.md` is the lab's text, filed verbatim; this file is commentary.

- Source: entry `G1321` ("RETURN 1ns-403-r2 and 1ns-404"), 2026-12-19 05:47 Europe/Istanbul. Claim: entry `G1320`, 05:44.
- `pulled_at` basis: the entry's own time, 05:47 +03.
- One entry covers two cards. The desk's own queue names two return paths, `returns/1ns-403-r2/` and `returns/1ns-404/`, so
  the entry is filed verbatim at both and is not split or edited here. This card's line is the one beginning `1ns-403-r2:`.
- What the line says: `packets/dia-20261219-0539/1ns-403-r2` at `d09aa17d`, 02:45:38.163 to 02:45:45.510 UTC, exit 0, 10/10,
  covering both named refusals, their precedence, valid fields and the legacy initializer. The card's `expect:` said `n=10`
  and the lane measured 10, so the count needs no reconciliation.
- Owed by the desk: the `G1321` return receipt for this card.

## Second run, 2026-12-19 06:39 +03: the 0637 packet, filed beside the G1321 return

This directory now carries two runs of the same card, and they are different packets:

- `RETURN.md` - `G1321` (05:47 +03), the `packets/dia-20261219-0539/1ns-403-r2` cut at `d09aa17d`, 10/10.
- `RECEIPT.txt`, `green.log`, `red.log` - the run delivered at 06:39 +03 of
  `packets/dia-20261219-0637/1ns-403-r2` (`RECEIPT.txt` 2171 B `2ea91ee1...`, `green.log` `093aebdb...`,
  `red.log` `eb9d19f3...`). No G number yet: the page's newest entry at 06:40 is `G1325`, a request.

The 0637 run, in its own numbers: 19 of 19 MANIFEST rows equal byte-for-byte; the patched row is
`SubtitleSidecarPlan.swift` 10933 B `567dbb44...`; every other module row matches `vendored:gor@052d96f6f7af` with zero
differences. Green: cold build, 6991 ms, exit 0, 10 PASS, 0 FAIL, `ALL_CHECKS_PASS n=10`. Red on the base `8f387a6b...`:
exit 1, 11 unique error lines, 6 messages. The receipt itself says the 05:47 10-of-10 was a different packet and does not
carry over.

Cross-check done here: the 0637 packet's `SubtitleSidecarPlan.swift` hashes to `567dbb44...` at 10933 bytes and its
MANIFEST has 19 data rows - both agree with the receipt.

Both runs measure the same card and both are filed verbatim. If the desk wants one run per directory, this run's three
files move to a variant directory on its word; nothing is deleted or renamed here without that word.
