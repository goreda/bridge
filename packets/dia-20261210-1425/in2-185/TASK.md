# in2-185 LOAD-SIZE-GUARD (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1425.

Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement, sha256 `85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c` in BASE-SHA256.txt. The base is NAMED here, not shipped in the packet: that is the pin+sha form, and 22 of the 26 packets in this tree that carry it hold a real return under `returns/<id>` (three hold the unfilled template, one holds nothing).

## Why this card exists

`load(path:)` (42-60) reads the whole file into memory and decodes it with no upper bound, so a wrong file (a 500 MB log renamed to .srt, or one line of 200 MB) is read and parsed before anything can refuse it. Every other refusal in this loader is typed; size is the one that is not checked at all.

## What to build

1. Add a configurable limit with a documented default for the file size and for a single line, checked before the decode and while splitting.
2. Refuse with a typed case that names which limit was hit and its value, so the caller can report it; never truncate silently.
3. Keep the existing refusals and their cases exactly as they are, and keep the loader pure apart from the file read it already does.
4. State the defaults in the doc comment with the reason for each number.

## Done means

- L1..L5 in `subtitle-track-tests`: a file over the size limit is refused with the size case and the limit in the payload; a line over the line limit is refused with the line case; a file exactly at each limit loads; the default limits are asserted; every existing case is unchanged.
- Run: `swift run subtitle-track-tests`. Paste the command, the PASS/FAIL counts and the exit code.

This lab has Swift 6.0.3 on Linux: the card is expected to RUN here, not to be parked as NOT_RUN. A row that cannot run is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base you started from, and a README that names the run command and its output. Nothing else.
