# bound-transcribe-counters-read

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Make the one optional transcription counters read time-bounded without changing its existing success or fallback behavior.

The baseline is the previously reviewed bridge packet `fetch-without-deadline` at `d4fe9d3ed641b2824aea347b6d0fa4e11554ea63`. Its source slice is `packets/dia-20261220-1633/fetch-without-deadline/files/slices/app.js`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Use the existing app deadline convention if approved and available in the implementation tree; otherwise return the proposed budget as a decision, do not invent a product threshold.
- Scope cancellation to the counters read. Preserve the current success-gated lazy import and caller-owned signal path elsewhere; do not add retry or require network access for tests.
- Use local injected fetch and timer doubles only. Never print headers or address, and do not call any live service.

## Product acceptance (NOT_RUN)

- Fake fast success still reaches the existing import, fake non-OK result does not, and fake deadline triggers the existing fallback without waiting indefinitely.
- Verify deadline cleanup on fast success, non-OK and timeout. A negative control leaving the timer active after success must fail.
- Use a fake clock; report the chosen duration and the source of its authority separately.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
