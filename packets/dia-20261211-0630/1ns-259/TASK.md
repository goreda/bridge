# 1ns-259 - LAUNCH-sub-scale: the launch `--sub-scale=` value as a typed reading

Block dia-20261211-0630. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

`mpv launch option --sub-scale=` is in the inventory and the module already owns the scale
semantic: `SubtitleTypography.defaultScale` (1.0), `minScale` (0.1), `maxScale` (10.0),
`adjustedScale(current:delta:reset:)` for an in-session change and
`renderedFontSize(scale:)` for the arithmetic. What the module does **not** have is a
reading of the launch value itself: a shell that receives `--sub-scale=1.5` as a string has
nothing in this module that turns that string into an accepted scale, or refuses it in a
way the shell can act on.

**This card adds the reading, not a second scale vocabulary.** `adjustedScale` keeps its
`Double?` contract and its callers; nothing here changes it, and no new scale type is
introduced. The refusals follow the shape the module and its neighbours already use:
`SubtitleTypography.FontSizeRefusal` (`:46`) and `SubtitleController.LaunchVisibilityRefusal`
(`:78`) - a typed case per distinguishable failure, never a silent clamp.

## Required surface

New file `Sources/GorAVSubtitles/LaunchSubScaleReading.swift`:

1. `public enum LaunchSubScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible`
   with exactly four cases: `.emptyValue`, `.notANumber(String)`, `.nonFinite`,
   `.outOfRange(Double)`. `description` names the field and the value, in the style of the
   module's other refusals.
2. `public struct LaunchSubScaleReading: Equatable, Sendable` carrying
   `public let scale: Double` and `public let source: Source`, with
   `public enum Source: Equatable, Sendable { case flagAbsent, configured }` and a public
   memberwise `init(scale:source:)`.
3. `public func launchSubScale(configured value: String?) -> Result<LaunchSubScaleReading, LaunchSubScaleRefusal>`
   - `nil` (flag absent) returns `.success(LaunchSubScaleReading(scale: SubtitleTypography.defaultScale, source: .flagAbsent))`
   - trim surrounding whitespace, then parse with `Double(trimmed)`
   - an empty or whitespace-only string returns `.failure(.emptyValue)`
   - a string that does not parse returns `.failure(.notANumber(raw))` carrying the value
     **as it was passed**, not the trimmed copy
   - a parsed value that is not finite returns `.failure(.nonFinite)`
   - a parsed value outside `SubtitleTypography.minScale ... SubtitleTypography.maxScale`
     returns `.failure(.outOfRange(parsed))` carrying the parsed value; the bounds are
     inclusive, and the value is **never clamped**
   - otherwise `.success(LaunchSubScaleReading(scale: parsed, source: .configured))`

**Order of the checks is part of the card**: empty, then not-a-number, then non-finite, then
range. `Double("nan")` parses, so a card that checks range first would report `nan` as
out-of-range and lose the distinction the case exists for.

No session state, no controller call, no renderer call. Pure function and values.

## Tests

`files/SUBSCALE-tests.swift`, ten top-level `check(...)` statements (S1-S10), no loops. The
run must print `ALL_CHECKS_PASS n=10`; a zero-check green is refused. The count is ten
because the fragment has ten check statements; it was derived from this fragment before any
run and is not adjusted after one.

## Base

The product file does not exist at `1351be55`, so there is no base export for it. The file
the card orders is carried whole as `files/base-SubtitleTypography.swift`, sha256
`937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b`, identical to
`Sources/GorAVSubtitles/SubtitleTypography.swift` at that commit.

The base run is against the **dependency closure** of `GorAVSubtitles` at `1351be55`
(146 files: `GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22, `GorAVNativeProbeKit` 5,
`GorAVSubtitles` 17, plus `GorAVCAtomics`), every file sha256-checked against its blob at
that commit, snapshot commit `d99339ca`. Against that closure the fragment is red on exactly
`LaunchSubScaleReading`, `LaunchSubScaleRefusal` and `launchSubScale`, and nothing else. A
return that compiles and counts `ALL_CHECKS_PASS n=10` is the receipt this card asks for.

`files/SYMBOL-ABSENCE.txt` is the pre-cut check the desk ran before writing the card: zero
occurrences of the three new names, with the commands and their output quoted.

## Definition of done

Return the new file whole, the run log with `ALL_CHECKS_PASS n=10`, and a LEDGER line for
`LAUNCH-sub-scale`. The gor call-site diff is NOT_RUN on macOS: the desk runs on macOS and
holds no gor tree, so the call site - the shell handing its `--sub-scale=` argument to this
reading - is named here and not faked. A return that changes `adjustedScale`, adds a second
scale type, or clamps a refused value is not this card.
