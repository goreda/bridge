# in2-324-r2 - the present heartbeat names why it has no line, instead of answering nil for four different silences

Cut by docs/feed/feed.py at 2026-12-19T08:11:47+0300. Lab in2. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: Sources/GorAVCore/PresentSampler.swift: - heartbeatLine() answers nil for four different silences - nothing noted yet, every sample aged out, every note dropped as invalid, and a now that is not a time - so a caller that stayed silent cannot say which
Platform: none beyond Foundation
Consumer: 25 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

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
- `files/Sources/GorAVCore/GorAVLogLines.swift`
- `files/Sources/GorAVCore/PresentSampler.swift`
- `files/Sources/run/HEARTBEATSILENCE-tests.swift`

Return path `returns/in2-324-r2/`.
