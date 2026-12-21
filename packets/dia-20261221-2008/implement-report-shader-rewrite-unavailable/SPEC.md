# implement-report-shader-rewrite-unavailable

Project: gor. Kind: change.
Base: gor 18e767792

## Claim and evidence

Expose rewrite preparation failure separately from valid unchanged shader output, preserving existing route output.

The baseline is the previously reviewed bridge packet `shader-bake-returns-its-input` at `d0092b10d4f8058ea0c2ace84b5dd9c4733d874a`. Its source slice is carried in this packet at `files/slices/PhotonSharpShaderGenerator.swift`: 28624 bytes, sha256 `1a596d389891e825941971244b29ddeff6e43e2c773294bd3c7fc6ebed5c3d59`, 738 lines, with six named line anchors in `files/anchors.tsv` and one pins row in `files/pins.tsv`. This card asks for a product change; no implementation is supplied here.

## Requested change

- Add a scoped result or diagnostic for the failed pattern-preparation branch, rather than guessing from string equality.
- Preserve the current output bytes for the legacy bake API and preserve main/temporal route composition and the existing compute-marker rejection.
- Exercise the failure through a deterministic injected preparer in tests. Do not claim the production regex fails.

## Product acceptance (NOT_RUN)

- An unavailable preparer returns original text and explicit rewrite-unavailable status; a valid no-match returns the same text with success.
- Main and temporal route text stay byte-identical against the pinned baseline; temporal still appends phase two.
- A control which drops the failure status fails without needing a GPU or malformed production input.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only and waits for a cleared diff; the lab is not asked to run the package launcher.

## What this packet checks, and what it does not

`bash run.sh` runs `files/check.py`, which proves four things about the bytes the card is written against: the carried slice is the pinned bytes (`bytes`, `sha256`), it has the pinned line count, the packet names its anchors, and each named line still has the recorded digest (`line`, `first_line`). Those are line-claim checks over the baseline, not a product test and not an exit-status gate on the product build.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `bytes`, `sha256`, `line`, `first_line` - and `files/check.py` reads each of them.

**Deliverable.** One patch, `implement-report-shader-rewrite-unavailable.patch`, carrying the change to the pinned `PhotonSharpShaderGenerator.swift`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** Baseline, not a changed candidate: the packet carries the pinned baseline bytes and line anchors, the desk's four checks are line-claim checks over those bytes, and no implementation of the requested change is supplied here. The product change is NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `1a596d389891e825941971244b29ddeff6e43e2c773294bd3c7fc6ebed5c3d59`, the acceptance tests named above, and one LEDGER row.
