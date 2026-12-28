# runner-stall-case - and the seek case that shares this packet

The packet is named for the 1ns card because a packet directory names one card in the ledger. The in2 card
`runner-seek-case` is dispatched against the same bytes and is recorded in its own queue and ledger row.

Cut 2026-12-28 07:53 +03. Base: goreda/gorav main at the sha in `BATCH.md`'s first line. The bytes are under
`files/`, every one of them read from that commit, with the sha256 of each in `BATCH.md` and in `MANIFEST.tsv`.

## What the two cards add

Two cases on the headless runner `Sources/e1-headless-tests/`, which is the runner that exists on this base:

- **1ns** adds `Sources/e1-headless-tests/StallCases.swift` and its own synthetic sink file. It does not edit `main.swift`.
- **in2** adds `Sources/e1-headless-tests/SeekCases.swift`. It does not edit `main.swift` either.

The edit points do not overlap, so the two returns cannot collide. `Package.swift` registration lines belong to the
desk and are added at landing; neither card touches that file.

## Why the two named targets are not in this packet

`play-headless-tests` and `playback-gate-tests` are not on this base and are not anywhere in the repository's history.
They belong to a cut batch that has not landed. A packet that shipped against them would send both cards to a directory
that does not exist, so the packet ships against the runner that is there and says so in `BATCH.md`.

## Acceptance

`acceptance due:` a line naming, for each card, the case it adds, the command that runs it, and the two measurements
that must differ: the stall case's behaviour before and after the change, and the seek case's. The desk records each in
`docs/DISPATCH.tsv` when its return arrives; a return without that line is refused by name.

## Runnable

`runnable=no reason=the packet carries source, the package manifest and a fixture, not a toolchain: the cards build in
the product repository, which is where the Swift toolchain and the vendored FFmpeg live.`
