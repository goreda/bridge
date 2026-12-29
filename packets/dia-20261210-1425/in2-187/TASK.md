# in2-187 SCHEDULE-LOOKUP-INDEX (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1425.

Target tree: goreda/gorav. Sources: `Sources/GorAVSubtitles/SubtitleSchedule.swift` at gorav commit `5cb5d9a27a095a4215bed7be640254c5dc655c81` - the decoder-only candidate tree, NOT main: its package is `GorAVDecoderOnlyCandidate` and its own subject line says it is not a production replacement. The base is named by sha256 in BASE-SHA256.txt; no export ships in the packet.

## Why this card exists

`activeCue(at:)` (SubtitleSchedule.swift:128-134) walks every cue for every sample. At 60 samples a second on a 50k-cue ASS file that is three million interval tests a second on the playback thread, for a result that depends only on the cue list. The type already carries an `OverlapIndex` for construction; the lookup path has no equivalent.

## What to build

1. Build a lookup structure once in `init` (sorted starts plus the existing overlap machinery) and answer `activeCue(at:)` from it, returning exactly what the scan returns today, including the LATEST-start rule for overlapping cues and the half-open interval.
2. The result must be identical for every input, not merely similar: a test compares the index against the current scan over a generated cue list.
3. Keep the initializer pure and allocation-light; no new dependency.
4. State the complexity of the lookup in the doc comment, and what it was before.

## Done means

- Q1..Q5 in a schedule test target: identical results against the scan on a generated list of 5,000 cues with overlaps, ties and gaps; the LATEST-start rule holds for three overlapping cues; an empty schedule returns nil; a cue ending exactly at t is not active (half-open); a timing check that 100,000 lookups over the 5,000-cue schedule complete well inside a stated bound, with the measured number pasted.
- Run: the schedule test target. Paste the command, the PASS/FAIL counts, the exit code and the measured timing line.

This lab has Swift 6.0.3 on Linux: the card is expected to RUN here. A row that cannot run is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed files, the whole test files, the base exports you started from, and a README that names the run commands and their output. Nothing else.
