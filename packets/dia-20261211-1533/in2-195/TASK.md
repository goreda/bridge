# in2-195 - CONF-hdr-fix-hdr-compute-peak: the peak-compute switch becomes a typed decision, and all three profiles reach the same seam

Block dia-20261211-1533. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 5 of `BACKLOG-IN2TINCT.md`, the first row that merges three profile rows because they are one key in three profiles. `P12Profile` carries `public var computeDynamicPeak: Bool { false }` at `StageGeometry.swift:75` - a **constant, not a decision**: the switch exists in the type and answers `false` for every profile no matter what any configuration says. The file's own header at `:70-72` states the reason it must not be invented: "No transition/knee or target peak is invented from a profile name."

The three configured rows that reach this seam are `CONF-hdr-fix-hdr-compute-peak`, `CONF-dolby-vision-hdr-compute-peak` and `CONF-sdr-fix-hdr-compute-peak`, and all three carry `no`. So the product's answer is `carried` in all three cases, and the type that says so should be derived from the configured value rather than a literal.

## The rule this card pins

**One key, one decision, three profiles, and the decision is derived, not spelled.** `hdr-compute-peak=no` means the peaks are **carried**: the signalled source peak when the stream signals one, the per-TRC default otherwise, and the display peak the target was built with. `yes` means **measured**, which is a presenter/GPU path this module does not have - so `yes` is answered with a typed refusal, never with the carried numbers under a measured label.

The flag has exactly two values in the profile rows (`no` and `yes`). An alias (`true`, `1`, `on`) is refused as unknown rather than accepted: the profiles never carry it, and a silent alias is an invented spelling. The match is case-sensitive.

## Required surface

New file `Sources/GorAVPlaybackCore/PeakComputeSelection.swift`:

1. `public enum PeakCompute: Equatable, Sendable { case carried, measured }`.
2. `public struct PeakComputeSelection: Equatable, Sendable` with exactly two members - `public let compute: PeakCompute` and `public let receipt: String` - a public memberwise initialiser, and
   `public static func forProfile(_ profile: P12Profile) -> PeakComputeSelection` returning `.carried` with the receipt `compute-peak:<profile>:carried`, where `<profile>` is the profile's own name (`sdr`, `hdr`, `dolbyVision`).
3. `public enum PeakComputeRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.empty`, `.unknownValue(reported: String)`, `.measurementNotAvailable`. `description` names the field and the value where there is one.
4. `public func selectPeakCompute(configured: String?) -> Result<PeakComputeSelection, PeakComputeRefusal>`:
   - `nil` and blank -> `.failure(.empty)`; the caller keeps the profile's own answer
   - trim, then `no` -> `.success(.init(compute: .carried, receipt: "compute-peak:no:carried"))`
   - trim, then `yes` -> `.success(.init(compute: .measured, receipt: "compute-peak:yes:measured"))`
   - anything else -> `.failure(.unknownValue(reported: <as passed, before the trim>))`
5. `public struct PeakPair: Equatable, Sendable` with exactly two members - `public let sourcePeakNits: Double` and `public let targetPeakNits: Double` - and a public memberwise initialiser.
6. `public func peaksForEncoder(_ plan: ToneMapPlan, selection: PeakComputeSelection) -> Result<PeakPair, PeakComputeRefusal>`:
   - `.carried` -> `.success(PeakPair(sourcePeakNits: plan.sourcePeakNits, targetPeakNits: plan.targetPeakNits))` - **the plan's own numbers, unchanged**, so a carried decision can never move a peak
   - `.measured` -> `.failure(.measurementNotAvailable)` - named, because this module has no measurement path and returning the carried numbers here would report a measurement that never happened

`StageGeometry.swift`, `RenderGraph.swift` and `ColorStage.swift` are reference only and are not edited.

## Tests

`files/PEAK-tests.swift`, **twelve** top-level `check(...)` statements, no loop. S1 nil, S2 blank, S3 the padded `no`, S4 `yes`, S5 the alias `true` refused, S6 `NO` refused by case, S7-S9 the three profiles all select `carried`, S10 the type's literal and the seam agree for all three profiles (`computeDynamicPeak == (compute == .measured)`), S11 a carried selection returns the plan's peaks unchanged, S12 a measured selection is refused by name. Run must print `ALL_CHECKS_PASS n=12`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `selectPeakCompute` on ten checks, `PeakComputeSelection`/`PeakComputeRefusal`/`PeakPair` where the tests construct them, and **nothing that exists at the base** - `P12Profile.computeDynamicPeak` and `ToneMapPlan` must not appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       PEAK-tests.swift -o .build/195-tests
LD_LIBRARY_PATH=.build ./.build/195-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `CONF-hdr-fix-hdr-compute-peak`, `CONF-dolby-vision-hdr-compute-peak` and `CONF-sdr-fix-hdr-compute-peak` - one line naming all three rows, since the card is one decision reaching all three. The app-side call site is NOT_RUN on macOS and is marked so.
