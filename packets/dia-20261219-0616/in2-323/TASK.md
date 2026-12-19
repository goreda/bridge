# in2-323 - an audio track record that cannot be built names why, instead of answering nil for a negative container stream index

Cut by docs/feed/feed.py at 2026-12-19T06:16:33+0300. Lab in2. Base vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd.
Gap: Sources/GorAVPlaybackCore/AudioTrackPlan.swift:18 - absence is indistinguishable from failure: guard index >= 0 else { return nil } [in isDefault]
Platform: none beyond Foundation
Consumer: 6 call site(s) of the symbol in the product tree this round read (vendored:gor@052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd)

## Acceptance

- a non-negative index builds the same record as before, with language, title and default flag intact
- index 0 is a real container stream index and builds
- a negative index is refused by name, carrying the value the caller passed
- the shipped failable init answers exactly as before and agrees with checked() on both branches
- a caller can switch on the refusal without a fallback case

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=12

Run: NOT_RUN here: no Swift toolchain on this host; the seat's run is the number

## Files

- `files/Package.swift`
- `files/Sources/run/TRACKINDEXREFUSAL-tests.swift`
- `files/Sources/GorAVPlaybackCore/AudioTrackPlan.swift`

Return path `returns/in2-323/`.
