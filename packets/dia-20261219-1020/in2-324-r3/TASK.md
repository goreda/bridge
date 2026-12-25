# in2-324-r3 - the present heartbeat names why it has no line, instead of answering nil for four different silences

Re-cut by the desk at 2026-12-19T10:20:49+0300. First cut by docs/feed/feed.py at 2026-12-19T08:11:47+0300; r2 at packets/dia-20261219-0811/in2-324-r2.
Lab in2. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: the product file: - heartbeatLine() answers nil for four different silences - nothing noted yet, every sample aged out, every note dropped as invalid, and a now that is not a time - so a caller that stayed silent cannot say which
Platform: none beyond Foundation
Consumer: 25 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

## Revision r3 - one value, in two places

r2 lost a round on `FAIL a live sample prints the line refused` (H-0991). The check noted a sample with
`completed: 1.25` and then asked for the line at `now: 1.0` - a query before the sample's own completion. The
window rule is `now - 10 < timestamp <= now` (`GorAVLogLines.swift:138`, stated at line 15), so the sample was
excluded by construction and the check could not pass on any machine. The neighbouring comparison passed with both
sides nil, which is why the pair looked green.

r3 changes exactly that: `now: 1.0` -> `now: 1.5` at `HEARTBEATSILENCE-tests.swift:35` and `:41`. The product
file `PresentSampler.swift` is byte-identical to r2 (sha256 `eb662d0d...`), every other check is untouched, and the
expected count is unchanged. This is a fixture-time defect, not a product defect.

How this check now goes red: put `now: 1.0` back and it fails with `refused`; nothing else in the packet moves.

## Acceptance

- an untouched sampler names .noSample, and the line stays nil
- a live sample prints the same line GorAVLogLines.presentLine prints on the same window
- samples that aged out name .allAgedOut, never .noSample: the sampler remembers that notes were taken
- every note dropped as invalid names .allDropped with the count
- a drop beside a live sample is not a refusal: the line still prints and the drop is still counted
- a NaN or infinite now names .nonFiniteNow and prints no line
- notedCount counts accepted and dropped notes alike and survives expire(now:)
- PresentEmitGate.due(outcome:) carries the refusal when it stayed silent for a reason, and does not arm the period
- the shipped due(line:) answers exactly as before and agrees with due(outcome:) on both branches

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=31

Run: NOT_RUN here: no Swift toolchain on this host; the seat's run is the number

## Files

- `files/Package.swift`
- `files/the product file`
- `files/the product file`
- `files/the product file`

Return path `returns/in2-324-r3/`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

