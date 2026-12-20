# report-shader-rewrite-unavailable

Project: gor. Kind: change. Independent reviewer: 1ns. Product implementation belongs to the project lane.

## Claim and evidence

Expose rewrite preparation failure separately from valid unchanged shader output, preserving existing route output.

The baseline is the previously reviewed bridge packet `shader-bake-returns-its-input` at `d0092b10d4f8058ea0c2ace84b5dd9c4733d874a`. Its source slice is `packets/dia-20261220-1824/shader-bake-returns-its-input/files/slices/PhotonSharpShaderGenerator.swift`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Add a scoped result or diagnostic for the failed pattern-preparation branch, rather than guessing from string equality.
- Preserve the current output bytes for the legacy bake API and preserve main/temporal route composition and the existing compute-marker rejection.
- Exercise the failure through a deterministic injected preparer in tests. Do not claim the production regex fails.

## Product acceptance (NOT_RUN)

- An unavailable preparer returns original text and explicit rewrite-unavailable status; a valid no-match returns the same text with success.
- Main and temporal route text stay byte-identical against the pinned baseline; temporal still appends phase two.
- A control which drops the failure status fails without needing a GPU or malformed production input.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
