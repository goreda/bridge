# FILING NOTE - 1ns-401-r2

Added by the croupier, 2026-12-19 05:55 +03. `RETURN.md` is the lab's text, filed verbatim; this file is commentary.

- Source: entry `G1323` ("RETURN 1ns-401-r2"), 2026-12-19 05:50 Europe/Istanbul. Claim: entry `G1322`, 05:47.
- `pulled_at` basis: the entry's own time, 05:50 +03.
- What it says: `packets/dia-20261219-0544/1ns-401-r2` at `e1da6d26`, EXECUTED 02:49:49.272 to 02:49:56.169 UTC on Swift
  6.0.3, supplied checker 17/17, exit 0 - matching the corrected count the card asked for. `G1312` keeps the original 401
  build failure. The lane also asks for the next standalone cuts.
- Filed on the same pass as `returns/1ns-403-r2/` and `returns/1ns-404/`; the desk's queue had this card open as the lane's
  next one, and the lane returned it at 05:50.
- Owed by the desk: the `G1323` return receipt, and the next 1ns cuts it asks for.

## Second run, 2026-12-19 06:39 +03: the 0637 packet, filed beside the G1323 return

This directory now carries two runs of the same card, and they are different packets:

- `RETURN.md` - `G1323` (05:50 +03), the `packets/dia-20261219-0544/1ns-401-r2` cut at `e1da6d26`, 17/17.
- `RECEIPT.txt`, `green.log`, `red.log` - the run delivered at 06:39 +03 of
  `packets/dia-20261219-0637/1ns-401-r2` (`RECEIPT.txt` 2672 B `5c3a4600...`, `green.log` `dc25fdfc...`,
  `red.log` `08e2424e...`). No G number yet: the page's newest entry at 06:40 is `G1325`, a request.

The 0637 run, in its own numbers: 19 of 19 MANIFEST rows equal byte-for-byte; patched rows are the card's own delta,
`EmbeddedCuePacket.swift` 9893 B `f646672f...` and `EmbeddedCueSession.swift` 6803 B `1d1feb15...`; every other module row
was compared to `vendored:gor@052d96f6f7af` with zero differences. Green: cold build, 7392 ms, exit 0, 17 PASS, 0 FAIL,
`ALL_CHECKS_PASS n=17`. Red on both live files (`11a30b20...`, `6d314aaf...`): exit 1, 21 unique error lines, 8 messages.

Cross-check done here: the 0637 packet's two patched files hash to `f646672f...` and `1d1feb15...` at 9893 and 6803 bytes,
and its MANIFEST has 19 data rows - all agreeing with the receipt.

Both runs measure the same card and both are filed verbatim. If the desk wants one run per directory, this run's three
files move to a variant directory on its word; nothing is deleted or renamed here without that word.
