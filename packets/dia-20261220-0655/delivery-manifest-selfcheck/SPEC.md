# delivery-manifest-selfcheck

Project: gorav. Kind: guard.

One claim: In `deliveries/gor-inventory-provenance-20261219` and `deliveries/gor-inventory-provenance-20261219-r2`, every MANIFEST.tsv row's `bytes` and `sha256` equal the file it names in that same directory, and the row set is that directory's file set - nothing unlisted, nothing missing, MANIFEST.tsv itself excluded from its own row set.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

These two directories are the delivery lane's own evidence: a reader checks a number in `PROVENANCE.md` against a row in the manifest, and the manifest is trusted to describe the bytes beside it. Nothing re-hashes them, so a file edited after the manifest was written still reads as verified.

## What is on the bridge today

At bridge `2fcf05f7` the first directory holds seven rows against seven files and the second three against three. `deliveries/gor-inventory-provenance-20261219-r2/MANIFEST.tsv` does not list itself, so the row set is the directory minus that file, and the checker prints the exclusion on its own `SCOPE` line instead of assuming it silently. The rows name `deliveries/gor-inventory-provenance-20261219/ARCHITECT-BLOCK.md`, `PROVENANCE.md`, `check-delta-disjoint.py`, `delta-new.tsv`, `delta-not-reproducible.tsv`, `inventory-a8153e1a-regen.tsv` and `inventory.py` - seven - and `deliveries/gor-inventory-provenance-20261219-r2/ARCHITECT-BLOCK.md`, `PROVENANCE.md` and `histogram.py`.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `MANIFEST_OK deliveries/gor-inventory-provenance-20261219` and `MANIFEST_OK deliveries/gor-inventory-provenance-20261219-r2`, exit 0.
- Red: the `bytes` cell of the `PROVENANCE.md` row in the second directory's MANIFEST.tsv changed to `5871` in a copy that is green first -> `BYTES deliveries/gor-inventory-provenance-20261219-r2 PROVENANCE.md 5871 5872`, `MANIFEST_FAIL deliveries/gor-inventory-provenance-20261219-r2 findings=1`, exit 1.
- The count base is rows per directory, printed on that directory's own `ROWS` line and not asserted as a fixed number: the claim is that the row set equals the file set, so a directory that legitimately gains a file stays green while a row that does not match its file goes red. The findings are counted beside the row count, and each directory prints its own pair of lines, so one green directory cannot cover for the other.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is the manifest against the directory it sits in: a file that is correct in both and wrong in what it says is not a finding here.

## Pin candidate

- `deliveries/gor-inventory-provenance-20261219-r2/MANIFEST.tsv:2` anchor `ARCHITECT-BLOCK.md` - the first row of the second directory, whose bytes the red arm moves

Pin generation stays with ops; this is the candidate, read off the tree named above.
