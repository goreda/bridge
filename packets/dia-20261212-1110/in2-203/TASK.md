# in2-203 - OBS-F01, OBS-F02: a stereo admission that does not match says which field failed

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `StereoLookStageSource.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 10 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, from the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (rows `OBS-F01`, `OBS-F02`). Measured at the base:

- `Sources/GorAVPlaybackCore/StereoLookStageSource.swift`, 14,605 B, 276 lines, blob `[product blob]`, sha256 `20f3d9dc7b741942...`
- `matches(session:source:sourceGeneration:acceptanceEpoch:)` `:101-106` is one Bool over seven conditions: session `:103`, source `:103`, sourceGeneration `:104`, acceptanceEpoch `:104`, then `selectedVideoIndex >= 0`, `uncroppedWidth > 0`, `uncroppedHeight > 0` on `:105`
- the admission's fields are at `:70-82`; the type is `@_spi(NativeStereoAdmission)`-constructed at `:84-99`

**Consumer, and what a user sees wrong:** `StereoLookStageAdapter` holds a `StereoLookStageSource` and drives the stage from the pulled host input, so `matches` is the gate that decides whether the admitted stereo look may still be driven. When it returns false the stage keeps the previous admission or drops the look - the viewer sees the VR180 SBS/TB projection stick to the wrong source, or fall back with no reason - and nothing in the tree can say whether the session, the generation, the epoch or an unusable frame width stopped it. Seven conditions, one "no".

## The rule this card pins

**A non-match names its field, and the Bool does not change.** The verdict is either `.matches` or `.mismatch(...)`, and `verdict.matched` must equal the Bool `matches()` returns. The conditions are judged in the shipped expression's own order - session, source, sourceGeneration, acceptanceEpoch, selectedVideoIndex, uncroppedWidth, uncroppedHeight - so with several fields wrong the answer is stable and names the first. A nil incoming generation never matches, exactly as the shipped `==` against `UInt64?` behaves.

**The verdict takes a plain snapshot, not the admission.** The admission's initialiser is `@_spi(NativeStereoAdmission)` and its file's transitive closure needs modules this export does not carry (see the desk note below), so the verdict is expressed over `StereoAdmissionSnapshot`. **The call site maps one to the other in five lines** - the lab adds, where the type is in scope:

```swift
extension StereoAdmissionSnapshot {
    init(_ admission: StereoLookRestrictedProjectionAdmission) {
        self.init(session: admission.session, source: admission.source,
                  sourceGeneration: admission.sourceGeneration,
                  acceptanceEpoch: admission.acceptanceEpoch,
                  selectedVideoIndex: admission.selectedVideoIndex,
                  uncroppedWidth: admission.uncroppedWidth,
                  uncroppedHeight: admission.uncroppedHeight)
    }
}
```

and calls `stereoAdmissionVerdict(accepted: StereoAdmissionSnapshot(admission), ...)` where `matches(...)` is called today. **That wiring is not desk-measured and no check claims it.**

`StereoLookStageSource.swift` is carried as the reference and is **not edited**.

## Required surface

New file `Sources/GorAVPlaybackCore/StereoAdmissionVerdict.swift`:

1. `public enum StereoAdmissionField: String, Equatable, Sendable, CaseIterable` with exactly the seven field names above.
2. `public enum StereoAdmissionMismatch: Error, Equatable, Sendable, CustomStringConvertible` with `.valueMismatch(field:expected:actual:)` (both sides as text) and `.unusableValue(field:value:)`; `description` names the field and, for a mismatch, both values.
3. `public enum StereoAdmissionVerdict: Equatable, Sendable` with `.matches` / `.mismatch(...)`, plus `public var matched: Bool` and `public var mismatch: StereoAdmissionMismatch?`.
4. `public struct StereoAdmissionSnapshot: Equatable, Sendable` carrying the seven values, public memberwise initialiser.
5. `public func stereoAdmissionVerdict(accepted:session:source:sourceGeneration:acceptanceEpoch:) -> StereoAdmissionVerdict`.

## Tests

`files/ADMISSION-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 everything equal matches, S2 a different session, S3 a different source, S4 a nil generation, S5 a stale generation, S6 a different epoch, S7 a negative video index as an unusable value, S8 a zero width, S9 a zero height, S10 with several fields wrong the first is named, S11 **equivalence**: over a 4x4x2x2x2 matrix (128 cases) `verdict.matched` equals the shipped rule re-stated from `:103-105`, S12 the descriptions name field and values.

**Desk check, measured, and what it does not prove (rule 64):**
- `StereoAdmissionVerdict.swift` alone: module build exit 0.
- runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`.
- **The reference file is not in the desk module.** Its closure could not be assembled on the desk's box: `LookParameters.swift:47` needs `RenderGraphStage` from `RenderGraph.swift`, which imports `GorAVCAtomics`, a module the export does not carry (`error: no such module 'GorAVCAtomics'`-class failure; measured by attempting the closure build, not assumed). So the desk proves the verdict and its equivalence to the shipped expression, **not** that it compiles beside the real admission type. The lab's full-module build is the first place that happens.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `StereoAdmissionVerdict`, `StereoAdmissionSnapshot`, `StereoAdmissionMismatch`, `StereoAdmissionField` or `stereoAdmissionVerdict` fails to compile, and **nothing that exists at the base** - `StereoLookRestrictedProjectionAdmission`, `StereoLookHostState`, `StereoLookStageSource` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       ADMISSION-tests.swift -o .build/203-tests
LD_LIBRARY_PATH=.build ./.build/203-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call-site mapping as written above, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F01` and `OBS-F02` naming both rows.

**No `NOT_RUN (macOS)` line on this card:** the verdict is pure arithmetic on values, measured on Linux.
