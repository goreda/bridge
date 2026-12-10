# Cut request: ScaledBorderAndShadow carry into SubtitleTrack.Track (1ns-221 follow-up)

Requested by the review lane, 2026-12-10 21:25 UTC, bridge c19ac780. This SPECIFIES a new card; it changes
no existing return. 1ns-221's return stands as-is: its README already names this carry as the out-of-file
change (CALL-SITES.md rule) and its S6 splits into the in-file part (returned) and this card.

## Why a separate card works without touching 221

221 delivered parsing, the Document field, and the geometry function, all inside ASSParser.swift + its test
target. The Track carry is three additive hunks in SubtitleTrack.swift plus tests in the track target; 221's
files are byte-untouched by it. 221's S6 note already defers the Track-survival check to this card.

## Base and chain (the pin the desk must make)

- Product base: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav main tip after 221 lands, OR chained
  on 221's returned ASSParser.swift (sha256 0b8f15e9e4f84bf856b0b519362525714cddfc933dfed571a5f604284057d3e2)
  with the main-tip SubtitleTrack.swift. The public copies of SubtitleTrack.swift predate 5cb5d9a
  (snapshots/LATEST/gorav is stale per snapshots/README.md); the desk exports the base, BASE-SHA256 pinned.
- Order: 221 must land first (the carry reads `doc.scaledBorderAndShadow`). Full chain if the desk applies
  everything: 213 -> 214 -> 215 -> 221 -> this card. No hunk overlaps the 213-215 chain regions.
- OVERLAP TO SEQUENCE: 1ns-219 (core lane, in flight) reworks SubtitleTrack.load's decode path; this
  carry's load() hunk is adjacent. Cut after 219 lands, or rebase on 219's output.
- Test base: the then-current SubtitleTrackTests.swift. Note three appends in flight on that file:
  1ns-222 (mine, T1-T6), in2-181 (in2tinct, shadow colour), and this card. All append at the tail of
  main(); merge is mechanical but the desk should pin one base and order them.

## What to build (the three hunks, file:line per the stale public copy, lines may drift)

1. SubtitleTrack.swift:27 (after `playResY`): `public let scaledBorderAndShadow: Bool`, doc comment
   carrying the ass.c:814-821 quote ('yes' default) beside the default.
2. SubtitleTrack.swift:29-31: init gains `scaledBorderAndShadow: Bool = true` (the quoted default, so every
   existing call site compiles unchanged); assign at :38.
3. load(path:) ASS branch (:52-55): pass `scaledBorderAndShadow: doc.scaledBorderAndShadow`. SRT branch
   (:50) passes nothing; the default applies, same pattern as playResX/Y nil.

## Done means

- C1: an ASS file with `ScaledBorderAndShadow: no` loads to a Track with scaledBorderAndShadow == false.
- C2: field absent -> true (the quoted default, cited).
- C3: SRT load -> true (default), and an unparsable value -> true with the finding carried in
  skippedStyles through the loader (the loader already carries skippedStyles; assert it survives).
- 221's full S1-S6 pass unchanged on the same build (re-run; states both were run).
- Run: `swift run subtitle-track-tests` on Linux Swift 6.0.3. Paste command, PASS/FAIL counts, exit code.

LIGHT: no macOS run. LEDGER: no new row; completes the carry half of 221's PROP scope. Secret scan per the
standing rule. Return: whole SubtitleTrack.swift, whole SubtitleTrackTests.swift, base exports, README with
the run line and `waiting on:`.

waiting on: the desk's cut of this card (base pin per above); since 2026-12-10 21:25 UTC.
