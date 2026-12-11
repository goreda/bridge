# 1ns-250 `PROP-secondary-sid`: the secondary sidecar selection as its own reading

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVSubtitles/SubtitleSidecarPlan.swift`, sha256 `8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846`, git blob sha1 `b61f306ff361f9e268d51d322a4fc812def1692d`, 9518 bytes, 207 lines.
- Row milestone: **M1**.
- `files/base-SubtitleSidecarPlan.swift` is that file byte for byte.

Row: `PROP-secondary-sid` (M1). The module already has `SubtitleSidecarSlot.secondary` for the load ledger, but `SubtitleSidecarPlan.select` returns a bare candidate with no slot, so nothing can report which slot a pick belongs to.

## What to build

In `SubtitleSidecarPlan.swift`:

1. `public struct SubtitleSidecarSlotSelection: Equatable, Sendable` with `slot: SubtitleSidecarSlot`, `candidate: SubtitleSidecarCandidate`, `selector: SubtitleSidecarSelector`.
2. `public static func selectForSlot(_ slot: SubtitleSidecarSlot, _ selector: SubtitleSidecarSelector, from candidates: [SubtitleSidecarCandidate]) -> Result<SubtitleSidecarSlotSelection, SubtitleSidecarPlanRefusal>`: resolves through the existing `select(_:from:)` so the two paths cannot disagree, and returns the pair. No new refusal cases: the existing set is the whole vocabulary.
3. A secondary read must never fall back to the primary: an empty set refuses `.noSidecars` and an ASS-only set refuses `.unsupportedASS`, exactly as `select` already does for the primary.

The file's own header says it is a selection policy with no file I/O and no discovery; this card keeps that true.

## Tests

`files/SECONDARY-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 primary slot carried
   - S2 secondary slot carried
   - S3 empty set refuses, no fallback
   - S4 ASS-only refused, not picked
   - S5 selector carried
   - S6 undiscovered path refused
   - S7 secondary never reports primary

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-SubtitleSidecarPlan.swift`. Expected red: the base has no `selectForSlot` and no `SubtitleSidecarSlotSelection`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the property read, marked **NOT_RUN on macOS**.
- One README line for `PROP-secondary-sid`: the row id, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

## Name corrected in round 215: `SubtitleSidecarSlotSelection`, not `SubtitleSidecarSelection`

The module already carries `public enum SubtitleSidecarSelection` at
`Sources/GorAVSubtitles/SubtitleSidecarSession.swift:7` (`case selected(path:slot:)`, `noExactSidecar`,
`refused(...)`), a session-level reading that is a different thing from this card's plan-level
pair. The earlier wording of this card ordered the same name and the return followed the card, so
the file could not compile inside its own module: ops's out-of-band batch
(`returns/1ns-batch-20261211-runs.md`, commit `708c32f`) reports
`invalid redeclaration of 'SubtitleSidecarSelection'` at `SubtitleSidecarPlan.swift:82` and
`'SubtitleSidecarSelection' is ambiguous for type lookup` at `:139`. The desk's ruling is the
smaller change: keep the module's existing enum untouched and give this card's struct its own
name, `SubtitleSidecarSlotSelection`. Nothing else in the card changes: `selectForSlot` still
resolves through `select(_:from:)`, the refusals are the same set, and the count stays n=7.
The tests fragment needs no edit; it never spells the type name.

**The product file is in the packet, re-cut by the desk, round 216.** `files/SubtitleSidecarPlan.swift`
sha256 `2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c` is the returned `b5487b9a…` file with one change and nothing else: the type is
`SubtitleSidecarSlotSelection` throughout (three occurrences), so it no longer collides with the
module's `public enum SubtitleSidecarSelection` at `SubtitleSidecarSession.swift:7`. `selectForSlot`,
the refusal set and the count `n=7` are untouched. This is the card's product file: your v2 return is
the counting runner against it, not a new product file, and you do not edit the product.
