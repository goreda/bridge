# implement-media-title-reads-with-its-own-fallback

Project: gor. Kind: change.
Base: gor 938f29ea0

## Claim and evidence

Give one existing display consumer an opt-in read of mediaTitle with its current title as the fallback.

The baseline is the previously reviewed bridge packet `prop-metadata-unread` at `eddf68c869232051318fd0ee1be60dfe3c7fa00b`. Its source slice is `packets/dia-20261220-1727/prop-metadata-unread/files/slices/ObservationSurface.swift`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- First identify one real display consumer at the actual implementation base. Bridge evidence establishes the declared property and generic store API, not the current production title source.
- Use a nonempty mediaTitle only through the chosen consumer and retain its current fallback when absent, unavailable or blank. Do not change generic observation, metadata payload handling or media loading.
- Keep title text local; do not include media names, URLs or raw metadata in logs or receipts.

## Product acceptance (NOT_RUN)

- With an isolated fake store, available title is selected; absent, unavailable and blank each preserve the original fallback.
- Update that one consumer without requiring store availability. Change and fallback paths should be exercised through it, not only a helper mock.
- Use arbitrary synthetic labels for tests. Do not claim current product titles are broken.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## What this packet checks, and what it does not

`bash run.sh` runs `files/check.py`, which proves four things about the bytes the card is written against: the carried slice is the pinned bytes (`bytes`, `sha256`), it has the pinned line count, the packet names its anchors, and each named line still has the recorded digest (`line`, `first_line`). Those are line-claim checks over the baseline, not a product test and not an exit-status gate on the product build. The slice is carried as `files/slices/ObservationSurface-for-media-title.swift`, the same 5851 bytes the `prop-metadata-unread` packet pinned, under a distinct name because other packets already carry `ObservationSurface.swift` (rule 71).

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `bytes`, `sha256`, `line`, `first_line` - and `files/check.py` reads each of them.

**Deliverable.** One patch, `implement-media-title-reads-with-its-own-fallback.patch`, carrying the change to the pinned `ObservationSurface.swift` baseline, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** Baseline, not a changed candidate: the packet carries the pinned baseline bytes and six line anchors, the desk's four checks are line-claim checks over those bytes, and no implementation of the requested change is supplied here. The product change is NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`, the acceptance tests named above, and one LEDGER row.
