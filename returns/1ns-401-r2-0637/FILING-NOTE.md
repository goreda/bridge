# FILING NOTE - 1ns-401-r2, the 0637 packet

Added by the croupier, 2026-12-19 06:41 +03. `RECEIPT.txt`, `green.log` and `red.log` are the lane's files, filed
byte-for-byte as they arrived; this file is commentary.

- This directory is `packets/dia-20261219-0637/1ns-401-r2` and nothing else. The card's earlier return, `G1323` of the
  `packets/dia-20261219-0544/1ns-401-r2` cut at `e1da6d26`, stays at `returns/1ns-401-r2/RETURN.md`.
- The number here belongs to this packet: 19 of 19 MANIFEST rows equal byte-for-byte; patched rows `EmbeddedCuePacket.swift`
  9893 B `f646672f...` and `EmbeddedCueSession.swift` 6803 B `1d1feb15...`, every other module row zero difference against
  `vendored:gor@052d96f6f7af`; green cold build 7392 ms, exit 0, **17 of 17**; red on both live files exit 1, 8 messages.
- `pulled_at` basis: the delivery time, 06:39 +03. **No G number is bound, and none will be:** this is our gor lane's
  run on its own Linux host, not a 1ns lab return, so a 1ns entry would attribute it to the wrong lab. If it needs a
  label later, the label says "our gor lane", not a G number.
