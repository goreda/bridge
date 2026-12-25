# implement-expose-observation-presence

Project: gor. Kind: change.
Base: gor 18e767792

## Claim and evidence

Expose whether a value was ever published without changing the existing value-only read or notification contract.

The baseline is the previously reviewed bridge packet `none-means-two-things` at `3f0ab6d5d668e74892b6e9ee8ee67d8a94a1409a`. Its source slice is carried in this packet at `files/slices/ObservationSurface.swift`: 5851 bytes, its digest in the payload, 163 lines, with six named line anchors in `files/anchors.tsv` and one pins row in `files/pins.tsv`. This card asks for a product change; no implementation is supplied here.

## Requested change

- Provide an opt-in presence-aware read on ObservationStore. An untouched property is absent; explicitly published unavailable is present with value `.none`.
- Keep this observation presence distinct from deduplicated notification. Do not emit an extra notification solely to make presence observable on the first unavailable publication.
- Keep existing value-only reads, notifications and locking behavior compatible.

## Product acceptance (NOT_RUN)

- Untouched and explicitly unavailable both read `.none` through the existing API, but the new API distinguishes them.
- Concrete then unavailable reports present unavailable; duplicate unchanged publications do not add notifications.
- A control which collapses presence back into the default fails the new presence assertion.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only and waits for a cleared diff; the lab is not asked to run the package launcher.

## What this packet checks, and what it does not

`bash run.sh` runs `files/check.py`, which proves four things about the bytes the card is written against: the carried slice is the pinned bytes (`bytes`, `sha256`), it has the pinned line count, the packet names its anchors, and each named line still has the recorded digest (`line`, `first_line`). Those are line-claim checks over the baseline, not a product test and not an exit-status gate on the product build.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `bytes`, `sha256`, `line`, `first_line` - and `files/check.py` reads each of them.

**Deliverable.** One patch, `implement-expose-observation-presence.patch`, carrying the change to the pinned `ObservationSurface.swift`, the acceptance tests named above, and exactly one LEDGER row.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
