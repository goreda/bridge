# explain-video-source-refusal

Project: gor. Kind: change. Independent reviewer: 1ns. Product implementation belongs to the project lane.

## Claim and evidence

Add an opt-in diagnostic for a refused video source replacement while retaining the existing Bool API and playback behavior.

The baseline is the previously reviewed bridge packet `video-source-refusal-reasons` at `c4afa28232ab6e7b9f779a6b50b4cd6a8d5db37e`. Its source slice is `packets/dia-20261220-1720/video-source-refusal-reasons/files/slices/PlaybackCore.swift`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Keep existing admission, in-flight/seek barriers, pause, cancellation and revision checks intact. Expose enough typed diagnostic information to distinguish the tested refusal paths without exposing asset names or paths.
- Keep existing Bool callers and successful source replacement behavior unchanged. No race, fallback, retry, or extra commit is authorized by this card.
- Do not claim a current user impact from the pinned source alone.

## Product acceptance (NOT_RUN)

- On an isolated fake source, test a successful replacement and two distinct refusal causes with the old Bool results unchanged.
- Show that a failed admission does not advance the active source or revision; add a negative control that collapses distinct diagnostic outcomes and fails.
- Run the product target on the changed revision, not only the baseline pin check.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
