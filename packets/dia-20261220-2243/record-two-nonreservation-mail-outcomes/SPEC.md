# record-two-nonreservation-mail-outcomes

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Add privacy-safe outcome reporting for the two shown transport sites outside the existing reservation outcome path.

The baseline is the previously reviewed bridge packet `reserve-link-delivery-indeterminate` at `d17ed602c8493d744acf9fbf4639343f2acca83a`. Its source slice is `packets/dia-20261220-1638/reserve-link-delivery-indeterminate/files/slices/magic-link-routes.mjs`. The file and named ranges are pinned in `files/pins.tsv` and `files/anchors.tsv`. This new card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Keep existing links, status results, retries, authorization and send behavior unchanged. Record each of the two sites with a bounded local outcome label, not a claim of actual recipient delivery.
- Do not record recipient identity, content, links, tokens or raw exception text. Do not add an extra mail call.
- Use injected fake transport and logger only; no live call, message, registry mutation or deployment.

## Product acceptance (NOT_RUN)

- Fake success and fake transport failure at each of the two call sites: one appropriate outcome event, no additional transport call and unchanged returned/raised result.
- A fake reservation-path case keeps its existing reporting, not a duplicate event.
- A negative control removing one of the new event emissions must fail.

The product lane must return the actual changed revision and run the appropriate product test target before claiming acceptance. Independent lab review is read-only, and waits for a cleared diff. Do not ask the lab to run the package launcher.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the referenced baseline bytes and all named line hashes, not implementation or runtime.
