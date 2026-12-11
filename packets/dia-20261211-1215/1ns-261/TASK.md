# 1ns-261 - PROP-seeking: the seek flag as a typed state that carries the origin it returns to

Block dia-20261211-1215. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports `seeking`, a boolean that is true while a seek is in flight. The product already
knows more than the flag: `PlayerControlPlane.swift:38-40` keeps `seekOrigin`, "the state a seek
began from (.playing or .paused); nil when not seeking", preserved "so a resolved seek returns
to its TRUE origin (r3 finding)". Nothing observes the property, and nothing turns the flag plus
that origin into a reading a shell can hold.

The two mistakes this card exists to refuse: defaulting a missing origin to `playing`, and
reporting an origin while the player is idle. A seek that returns to the wrong state is a
playback defect the user sees, and a silent default is how it gets in.

## Required surface

New file `Sources/GorAVPlaybackCore/SeekReportReading.swift`:

1. `public enum SeekReturnState: String, Equatable, Sendable` with exactly two cases:
   `.playing` and `.paused`, raw values `"playing"` and `"paused"`.
2. `public enum SeekReport: Equatable, Sendable` with exactly three cases: `.unavailable`,
   `.idle` and `.seeking(returnTo: SeekReturnState)`.
3. `public enum SeekReportRefusal: Error, Equatable, Sendable, CustomStringConvertible` with
   exactly five cases: `.empty`, `.notABool(reported: String)`, `.returnStateMissing`,
   `.returnStateOnIdle(reported: String)` and `.returnStateUnrecognised(reported: String)`.
   `description` names the field and the value, in the style of the module's other refusals.
4. `public func seekReport(reported: String?, returnTo: String?) -> Result<SeekReport, SeekReportRefusal>`:
   - `nil` reported returns `.success(.unavailable)` - the property is absent, which is not the
     same fact as "not seeking"
   - trim the reported string; empty or whitespace-only returns `.failure(.empty)`
   - accepted true tokens: `yes`, `true`, `1`; accepted false tokens: `no`, `false`, `0`;
     comparison is case-insensitive. Anything else returns
     `.failure(.notABool(reported:))` carrying the string **as it was passed**
   - false: a non-nil `returnTo` is a contradiction and returns
     `.failure(.returnStateOnIdle(reported:))` carrying it as passed; otherwise
     `.success(.idle)`
   - true: a nil `returnTo` returns `.failure(.returnStateMissing)` - **never defaulted to
     `.playing`**; a trimmed, case-insensitive match on the two raw values returns
     `.success(.seeking(returnTo:))`; anything else returns
     `.failure(.returnStateUnrecognised(reported:))` carrying it as passed

No player coupling, no observation registration, no shell code. Pure function and values. Do
not change `PlayerControlPlane`: this reading agrees with `seekOrigin`, it does not replace it.

## Tests

`files/SEEKREPORT-tests.swift`, ten top-level `check(...)` statements (S1-S10), no loops. The run
must print `ALL_CHECKS_PASS n=10`; a zero-check green is refused by the runner's own `n=0` exit 1.

## Base

The file does not exist at `1351be55`, so there is no base export for it.

The base run is against the **dependency closure** of `GorAVPlaybackCore` at `1351be55`:
`GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22, `GorAVNativeProbeKit` 5, `GorAVSubtitles` 17,
plus `GorAVCAtomics` - **146 files**, every one sha256-checked against its blob at that commit,
snapshot commit `d99339ca`. Against that closure the fragment is red on exactly `SeekReport`,
`SeekReturnState`, `SeekReportRefusal`, `seekReport` and the missing file, and nothing else.

`files/PlayerControlPlane.swift` is the lifecycle file as the desk holds it from the wider export
at gorav `5d90e4a7` (sha256 `39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2`,
94 lines). It is reference: the reading agrees with `seekOrigin` at `:40` and must not edit it.

`files/SYMBOL-ABSENCE.txt` is the pre-cut check: zero occurrences of the four new names and of a
`seeking` property in the whole 125-file export.

## Run

Build the module from the closure's glob with this card's new file inside it, then build and run
the counting runner as the other cards of this block do, with `-parse-as-library`. Paste the
commands, the module build result, the runner build result, and the run's own line.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=10`, and a
LEDGER line for `PROP-seeking`. The gor call-site diff is NOT_RUN on macOS and is marked so on
the card; do not fake it.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the
run commands and their output. Secret scan as in every card of this block.
