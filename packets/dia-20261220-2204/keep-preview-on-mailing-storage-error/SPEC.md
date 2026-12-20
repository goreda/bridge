# keep-preview-on-mailing-storage-error

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Make a failed stored-selection read fall back to Preview without silently choosing a different mailing document.

The baseline is the previously reviewed bridge packet `mailing-default-switches-on-storage-failure` at `d0092b10d4f8058ea0c2ace84b5dd9c4733d874a`. Its source slice is `packets/dia-20261220-1824/mailing-default-switches-on-storage-failure/files/slices/admin.js`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Use the same Preview fallback for missing storage and failed reads; keep a valid existing Preview or Copy selection unchanged.
- Distinguish a failed read in the existing local status channel without including raw exception, storage value or user data.
- Do not change the send path, perform any actual send, or write repaired state as part of a failed read.

## Product acceptance (NOT_RUN)

- With stubbed storage: missing selects Preview, valid Copy selects Copy, thrown read selects Preview and records read failure.
- The missing case must not claim a storage failure; none of these cases sends or writes anything.
- A control restoring the Copy-on-error fallback fails the thrown-read assertion.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
