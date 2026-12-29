# in2-186 SSA-V4-DECISION (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1425.

Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleTrack.swift`, `Sources/GorAVSubtitles/ASSParser.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement. The base is named by sha256 in BASE-SHA256.txt; no export ships in the packet.

## Why this card exists

`SubtitleTrack.load` accepts `.ssa` and normalizes it to format "ass" (SubtitleTrack.swift:15 and :44), while `ASSParser` recognizes only `[V4+ Styles]` (ASSParser.swift:4). A real SSA v4 file uses `[V4 Styles]` with a different field order, so its whole style table lands in `skippedStyles` and the cues render with defaults. The user sees subtitles in the wrong style and nothing says why. The backlog problem statement is packets/w-0265-ssa-v4-format/PROBLEM.md; this card makes that decision executable.

## What to build

1. Decide and implement one of the two behaviours, and say which in the doc comment: either parse `[V4 Styles]` into the existing style type (field order and the v4-only columns mapped explicitly), or refuse a v4 style table with a typed refusal that names the section.
2. Silent degradation is not an option: a v4 file whose styles cannot be represented must produce a refusal or a typed finding at the loader entry point, not only entries in `skippedStyles`.
3. Keep `.ssa` normalization to "ass" and every existing ASS case unchanged.
4. If the v4 field order cannot be mapped without guessing a column, refuse and name the column; do not infer.

## Done means

- V1..V6 in `subtitle-ass-tests` and `subtitle-track-tests`: a minimal v4 style row is either parsed into the style type with the expected field mapping, or refused with the named case; a v4 file with a v4-only column behaves per the chosen path and says so; a v4+ file is untouched; an `.ssa` extension still reports format "ass"; the chosen behaviour is asserted, not just described; existing fixtures unchanged.
- Run: `swift run subtitle-ass-tests` and `swift run subtitle-track-tests`. Paste both commands, the PASS/FAIL counts and the exit codes.

This lab has Swift 6.0.3 on Linux: the card is expected to RUN here. A row that cannot run is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed files, the whole test files, the base exports you started from, and a README that names the run commands and their output. Nothing else.
