# implement-explain-video-source-refusal

Project: gor. Kind: change.
Base: gor 938f29ea0

## Claim and evidence

Add an opt-in diagnostic for a refused video source replacement while retaining the existing Bool API and playback behavior.

The baseline is the previously reviewed bridge packet `video-source-refusal-reasons` at `c4afa28232ab6e7b9f779a6b50b4cd6a8d5db37e`. Its source slice is carried in this packet at `files/slices/PlaybackCore.swift`: 91489 bytes, its digest in the payload, 1690 lines, with nine named line anchors in `files/anchors.tsv` and one pins row in `files/pins.tsv`. This card asks for a product change; no implementation is supplied here.

## Requested change

- Keep existing admission, in-flight/seek barriers, pause, cancellation and revision checks intact. Expose enough typed diagnostic information to distinguish the tested refusal paths without exposing asset names or paths.
- Keep existing Bool callers and successful source replacement behavior unchanged. No race, fallback, retry, or extra commit is authorized by this card.
- Do not claim a current user impact from the pinned source alone.

## Product acceptance (NOT_RUN)

- On an isolated fake source, test a successful replacement and two distinct refusal causes with the old Bool results unchanged.
- Show that a failed admission does not advance the active source or revision; add a negative control that collapses distinct diagnostic outcomes and fails.
- Run the product target on the changed revision, not only the baseline pin check.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only and waits for a cleared diff; the lab is not asked to run the package launcher.

## What this packet checks, and what it does not

`bash run.sh` runs `files/check.py`, which proves four things about the bytes the card is written against: the carried slice is the pinned bytes (`bytes`, `sha256`), it has the pinned line count, the packet names its anchors, and each named line still has the recorded digest (`line`, `first_line`). Those are line-claim checks over the baseline, not a product test and not an exit-status gate on the product build.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `bytes`, `sha256`, `line`, `first_line` - and `files/check.py` reads each of them.

**Deliverable.** One patch, `implement-explain-video-source-refusal.patch`, carrying the change to the pinned `PlaybackCore.swift`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** Baseline, not a changed candidate: the packet carries the pinned baseline bytes and nine line anchors, the desk's four checks are line-claim checks over those bytes, and no implementation of the requested change is supplied here. The product change is NOT_RUN.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
