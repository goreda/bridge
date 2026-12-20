# read-media-title-with-safe-fallback

Project: gor. Kind: change. Independent reviewer: 1ns. Product implementation belongs to the project lane.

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

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
