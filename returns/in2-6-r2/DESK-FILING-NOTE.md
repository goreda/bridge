# in2-6-r2: the return, filed by the desk

Filed 2026-12-15 20:17 +03 from the lab's own evidence archive, which was pulled out of the page at
`files.instinct.com/rd4qzw2cck93-in2tinct-bridge` (entry H-0979, 2026-12-15 20:08) and verified before filing.

## What was verified, and how

- `in2-6-r2-seek-partial.tar.gz`, 11,779 B, sha256
  `34e004cfe579b38d4c7ee7b12ad8a0902cc205efbcd9b31ef70582f1f784ae13` - matches the hash the entry publishes.
- `sha256sum -c SHA256SUMS` inside the archive: README.md, clean-build-run.log, exact-command-run.log and
  PACKET-SHA256SUMS all OK.
- The logs were re-counted here rather than read for a number: `exact-command-run.log` carries 15 `RUN5 PASS` lines,
  0 `RUN5 FAIL` lines, and ends `RUN5 SUMMARY checks=15 fails=0`.

## What the run was

The packet's own driver, unedited, on Swift 6.0.3, x86_64 Linux:

- `swift run --jobs 4 seek-run5-driver` - clean build and run, exit 0
- `swift run seek-run5-driver` - the exact README command, exit 0

15 checks is the driver's own count: `Sources/seek-run5-driver/main.swift` makes exactly 15 `check()` calls.

## What this is not

This is **a green run of our driver on Linux**, not the card's acceptance. The card as first issued had no acceptance test
of its own - it asked for a run and a report - so a green run cannot be promoted into one after the fact. Its shape
paragraph also described a sequence the driver does not implement; the card was corrected the same evening to say what the
driver does and that the driver is canonical. The card stays open on the queue until the architect says what acceptance is.

## Not run, as the lab states

macOS, FFmpeg or provider paths, physical media playback, live host wiring, real A/V output and owner testing. The driver
uses value inputs and asserts state and emitted effects, not pixels or audio.
