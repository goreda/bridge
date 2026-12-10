# 1ns-223 CUE-INTERVAL (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.


Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/SubtitleCue.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleCue.swift`, sha256 in BASE-SHA256.txt.

## Why this card exists

`SubtitleCue` documents the half-open interval [startSeconds, endSeconds) and `contains` implements it, but nothing rejects or reports `endSeconds <= startSeconds`. Such a cue is never visible (the half-open test can never be true) yet it still takes an index, shifts the schedule and feeds the plan identity, so a broken SRT line becomes an invisible cue instead of a reported defect.

## What to build

1. Reject at parse time with a named reason and a count, the way `skippedStyles` already works for ASS styles: a cue with `endSeconds <= startSeconds` is refused by the parser with a typed reason that says which defect it is (zero-length and negative-length are separate cases, not one generic invalid), dropped from the schedule, and counted on the load path.
2. The count must reach `SubtitleTrack.Track` and be visible at the loader entry point, never dropped between parser and consumer.
6. Never clamp. Clamping invents a time: a zero-length cue clamped to a minimum duration becomes a cue the author never wrote, and the shift from an invisible cue still taking an index stays hidden. Rejection with a reason and a count is the whole point of the card.
3. The half-open semantics and every existing cue identity stay exactly as they are.

## Done means

- I1..I6 in `subtitle-srt-tests` and `subtitle-track-tests`, and every assertion names both the reason case and the count: a zero-length cue is refused with its named reason, dropped and counted; a negative-length cue is refused with its own reason, not the zero-length one, dropped and counted; a normal cue is untouched; the count appears on Track; an SRT with three broken blocks reports three; the existing fixtures produce the same cues as today.
- Run: `swift run subtitle-srt-tests` and `swift run subtitle-track-tests`. Paste both commands, the PASS/FAIL counts and the exit codes.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
