# transcode-manifest-digests

Project: transcode. One claim: In transcode's file manifest, both digests of a row describe the file that row names.

## Status: pin owed

No tree of transcode is on the bridge, so this row's claim cannot be measured from here and no pin is
invented. What is fixed is the claim, the checker's behaviour and both arms; ops supplies the pin
(the file and line, with its anchor text) from transcode's landed bytes.

## The gap

If transcode carries a FILES.tsv of the same shape, it has the same unverified pair of digests. If it carries none, the row is 'the manifest exists and verifies itself', and the card ships the checker and the manifest writer together.

## Acceptance (python3 only)

- Green: `DIGESTS_OK <n>/<n>`, exit 0
- Red: one byte appended to one listed file -> `sha256 mismatch <path>` and `blob mismatch <path>`, `DIGESTS_FAIL <n-1>/<n>`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, with every case printing its captured lines and exit status.

## Pin candidate

Owed by ops: the transcode file and line that carries the claim, plus the anchor text. The checker is the
same one shipped with the two digests rows; only the tree and the pin change.
