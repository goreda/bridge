# expose-observation-presence

Project: gor. Kind: change. Independent reviewer: 1ns. Product implementation belongs to the project lane.

## Claim and evidence

Expose whether a value was ever published without changing the existing value-only read or notification contract.

The baseline is the previously reviewed bridge packet `none-means-two-things` at `3f0ab6d5d668e74892b6e9ee8ee67d8a94a1409a`. Its source slice is `packets/dia-20261220-1814/none-means-two-things/files/slices/ObservationSurface.swift`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Provide an opt-in presence-aware read on ObservationStore. An untouched property is absent; explicitly published unavailable is present with value .none.
- Keep this observation presence distinct from deduplicated notification. Do not emit an extra notification solely to make presence observable on the first unavailable publication.
- Keep existing value-only reads, notifications and locking behavior compatible.

## Product acceptance (NOT_RUN)

- Untouched and explicitly unavailable both read .none through the existing API, but the new API distinguishes them.
- Concrete then unavailable reports present unavailable; duplicate unchanged publications do not add notifications.
- A control which collapses presence back into the default fails the new presence assertion.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
