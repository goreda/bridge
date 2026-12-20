# Desk note, batch 2026-12-20 06:55

Eight cards cut from `ROWS.md` in this directory, measured on the bridge tree at `b35b3ae9` and re-measured on `2fcf05f7`. Every one of the eight was green on the tree it was cut against, and each wrapper proves its copy green before it moves one thing.

## Three counts corrected against the rows file

1. `gorav-decl-unique`: the rows file says "the 149 Swift files under Sources declare 606". Measured, Sources holds 149 files of which 146 are Swift - the other three are the C module's own files - and the 606 declarations sit across those 146. The card states 146 and says why 149 is a different base.
2. `middots-cache-token`: 55 is the count of relative specifiers in the four browser files, and it equals the token occurrences in the eight files because every one of the 55 sits on a specifier. The six relative specifiers in the service and test files carry no `?v=` token at all; the card says so rather than implying all 61 do.
3. `middots-import-resolution`: the 47 distinct specifiers include the two dynamic `import('...')` forms in `app.js` (lines 1317 and 1325). A scan that reads only `from '...'` and `import '...'` finds 45 and misses those two, so the card names the four forms it counts.

## The delivery directories moved under the cut

The two `deliveries/gor-inventory-provenance-20261219*` directories were re-pointed between the two commits above, and the first one gained a checker and a seventh row. So the delivery card does not assert a fixed row count: it asserts that each row's bytes and sha256 match the file it names and that the row set equals the file set, and it prints the row count on its own `ROWS` line. At `2fcf05f7` those counts are 7 and 3.

## One finding, recorded and not cut

Our own evidence directory does not partition: in the first delivery directory one site appears in both `delta-new.tsv` and `delta-not-reproducible.tsv`, and each file also carries one row twice. 656 + 644 rows against 1,091 in the regenerated inventory - if the two files are meant to partition, one row is double-counted. This is a defect in the delivery lane's own evidence, so it is recorded here and handed to ops; no card is cut on it.

## The eight cards

| card | lab | tree |
|---|---|---|
| gorav-manifest-bytes | 1ns | `snapshots/main-bytes/gorav-4b651d8d-modules` |
| gorav-decl-unique | 1ns | `snapshots/main-bytes/gorav-4b651d8d-modules` |
| gorav-platform-imports | 1ns | `snapshots/main-bytes/gorav-4b651d8d-modules` |
| gorav-import-edges | 1ns | `snapshots/main-bytes/gorav-4b651d8d-modules` |
| gorav-file-shape | 1ns | `snapshots/main-bytes/gorav-4b651d8d-modules` |
| middots-cache-token | in2 | `snapshots/middots-lane1-6db9794` |
| middots-import-resolution | in2 | `snapshots/middots-lane1-6db9794` |
| delivery-manifest-selfcheck | 1ns | the two `deliveries/gor-inventory-provenance-20261219*` directories |

Each packet: `SPEC.md`, `run.sh`, `files/check-<id>.py`, `files/check-pins.py`, `files/pins.tsv`, `MANIFEST.tsv`. Each `run.sh` prints `ALL_CHECKS_PASS n=4`.
