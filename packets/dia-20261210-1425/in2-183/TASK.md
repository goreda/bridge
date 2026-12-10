# in2-183 EMBEDDED-LIFETIME (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1425.

Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleSidecarSession.swift`, sha256 in BASE-SHA256.txt.

## Why this card exists

`embeddedActive` (line 32) is written by `routeEmbedded` (136-146) and cleared only by a matching `.disappeared` or by `expireEmbedded` when the cue's end time passes. `reset()` (109-112) clears the loads, the generation and the controller, and `close()` (161-166) closes the ledger and the producer, but neither touches `embeddedActive`. After a reset or a close the map still holds identities and cues from a session that no longer exists, and the next `routeEmbedded` compares new identities against stale ones.

## What to build

1. Clear `embeddedActive` in `reset()` and in `close()`, and report how many entries were dropped, as a typed value the caller can log; a silent clear is the same fault in reverse.
2. A `.disappeared` event that arrives for an identity no longer in the map stays a no-op, as it is today.
3. `expireEmbedded` keeps its clock-side behaviour unchanged; this card adds the two explicit lifetimes, it does not rewrite the time-based one.
4. No new dependency, no AppKit, no I/O.

## Done means

- E1..E5 in `subtitle-controller-tests`: a reset with two active embedded cues clears both and reports 2; a reset with none reports 0; a close with one active cue clears it and reports 1; a `.disappeared` after a reset is a no-op and does not resurrect the entry; the existing embedded-route and expiry cases are unchanged.
- Run: `swift run subtitle-controller-tests`. Paste the command, the PASS/FAIL counts and the exit code.

This lab has Swift 6.0.3 on Linux: the card is expected to RUN here, not to be parked as NOT_RUN. A row that cannot run is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
