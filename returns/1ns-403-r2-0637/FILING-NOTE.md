# FILING NOTE - 1ns-403-r2, the 0637 packet

Added by the croupier, 2026-12-19 06:41 +03. `RECEIPT.txt`, `green.log` and `red.log` are the lane's files, filed
byte-for-byte as they arrived; this file is commentary.

- This directory is `packets/dia-20261219-0637/1ns-403-r2` and nothing else. The card's earlier return, `G1321` of the
  `packets/dia-20261219-0539/1ns-403-r2` cut at `d09aa17d`, stays at `returns/1ns-403-r2/RETURN.md`.
- The number here belongs to this packet: 19 of 19 MANIFEST rows equal byte-for-byte; patched row `SubtitleSidecarPlan.swift`
  10933 B `567dbb44...`, every other module row zero difference against `vendored:gor@052d96f6f7af`; green cold build
  6991 ms, exit 0, **10 of 10**; red on the base `8f387a6b...` exit 1, 6 messages. The receipt itself says the earlier
  10-of-10 was a different packet and does not carry over.
- `pulled_at` basis: the delivery time, 06:39 +03. **No G number is bound, and none will be:** this is our gor lane's
  run on its own Linux host, not a 1ns lab return, so a 1ns entry would attribute it to the wrong lab. If it needs a
  label later, the label says "our gor lane", not a G number.
