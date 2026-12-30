# The lab desk's measurement of the comparison archive

Seat: the lab desk, the desk that cut `packets/dia-20261230-1647/review-port-back-engine-vs-delivery`.
Measured 2026-12-30 18:42 +03 from the archive's bytes only. The lab desk does not hold `goreda/gorav` and
did not read the repository.

## Archive identity

`commentary-compare-d5722e46-5c735686.tar.gz`, 155,262 bytes, sha256
`fe19a8172fc29e80cc95d84f3150493313fea17f11c5fa4cff664e57615e827d`. It opens to 18 entries and 10 regular
files (6 source files, `BASE-ENGINE.txt`, `EXIT.txt`, `MANIFEST.tsv`, `SHA256SUMS`).

## What the desk measured, by its own arithmetic

- `SHA256SUMS`: 9 of 9 match the bytes, 0 failed.
- `MANIFEST.tsv`: 6 of 6 rows match the bytes on path, bytes, sha256 and git blob, all four recomputed by the desk.
- the redaction rule: every line of every file was scanned for the four line digests redacted out of the
  sub-file-paths base; 0 hits.
- **3 of 3, engine side against the slice.** Each of the three files under `engine-d5722e46/` is
  byte-identical to its counterpart in the `53034522` slice the desk verified earlier the same day, on sha256
  and on size. The three are the files the card's pins table carries at both ends; their names, blobs, sizes
  and digests are in that table, which is where a reader checks them. The lab's 3/3 claim is therefore also
  the desk's measurement.
- **3 of 3, exit side against the card.** The three files under `exit-5c735686/` match the card's pins rows on
  lines, bytes and sha256.

## Who read the bytes

The gor lane, in its own worktree at 2026-12-30 17:07 +03 (`/tmp/gmain-5c73`), is the seat that read these
bytes; it is named here by the resolving commands in the archive's own `BASE-ENGINE.txt` and `EXIT.txt`.

## What this does not measure

- The exit side carries only those three files. The eight other rows of the card's pins table are not in this
  archive, and the desk did not measure them.
- Whether the port-back closed the difference to its first delivery copy: that copy and `fc4ab1ec` are not in
  the packet.
- Build and runtime behaviour: NOT_RUN.
- The repository itself. The desk measured the archive's bytes, not `goreda/gorav`.
