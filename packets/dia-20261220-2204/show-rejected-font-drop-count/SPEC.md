# show-rejected-font-drop-count

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Make rejected font drops visible while retaining partial success and the existing accepted-font selection behavior.

The baseline is the previously reviewed bridge packet `drop-discards-a-rejected-font` at `3f0ab6d5d668e74892b6e9ee8ee67d8a94a1409a`. Its source slice is `packets/dia-20261220-1814/drop-discards-a-rejected-font/files/slices/app.js`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Count rejections within a single dropped batch and show the count in the existing UI status surface without listing file names or paths.
- Keep successful imports and the existing last-success redraw and selection. A fully rejected batch must not select a new font.
- Do not change the acceptance policy for fonts or touch the storage or sharing path.

## Product acceptance (NOT_RUN)

- Use a local stub: accept/reject/accept produces two successful imports, one reported rejection, and the same last-success selection.
- All-success keeps the current success behavior; all-rejected reports the correct count and preserves selection.
- A control that suppresses the reject count fails the mixed-batch assertion.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
