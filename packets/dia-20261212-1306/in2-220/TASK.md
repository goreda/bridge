# in2-220 - the witness measures presence first, so it can go red without stopping the target

Block dia-20261212-1306. Module: GorAVPlaybackCore (the predicate), call site `hosttransform-tests`. Size S. Base pin: gorav `7e9446b5`.

Provenance: owner decision 2026-12-12 13:04, correcting the desk's first shape for this card. Full run requested by architect block dia-20261207-1415; no pilot hold.

## Why this row, measured

`in2-217`'s witness (`DISPLAYSIZE-tests.swift`) lives **in a packet**, not in the tree, and the product does not carry `DisplaySize.swift` at all (probed 12:59: **404** on `goreda/gorav`'s default branch). So nothing in the tree says whether the product has been fixed.

The obvious witness - a check in `Sources/hosttransform-tests/main.swift` that calls `displaySize` - is **wrong**, and the owner named why: a check that calls a symbol the product does not carry does not go red, it **stops the target compiling**, and every other check in that target goes silent with it. A blind target is worse than a red one.

## The rule this card pins

**A witness measures presence before it measures the symbol.** `productFileState` answers `.present(path:)`, `.missing(message:)` or `.noRoot`, and the missing message names the file **and the card that introduces it**: `missing: DisplaySize.swift (in2-217 not in product)`. Nothing throws, nothing stops the target, and the other checks in that target keep running.

The symbol-level check belongs to the card that lands after the file is in the product; this one is useful before and after.

## Call site (fenced, applied by the lab)

`Sources/hosttransform-tests/main.swift`, at the end of the check list:

```swift
// The product witness: presence first, so this target keeps compiling whether or not the file is there.
let productExpectations = [
    ProductFileExpectation(path: "Sources/GorAVPlaybackCore/DisplaySize.swift", card: "in2-217"),
]
for state in productFileStates(productExpectations, repoRoot: FileManager.default.currentDirectoryPath) {
    if case .missing(let message) = state { print("FAIL product-witness \(message)") }
}
```

Red today (the file is not in the product), green the day `in2-217` reaches it, and the target compiles in both worlds.

## Claims, and which of them this card can prove (the split, stated)

1. **Presence is measured without throwing** - `.present` only for a probed path, `.missing` with a message, `.noRoot` for a missing root. **Proven on Linux**: `ALL_CHECKS_PASS n=14`, zero `^FAIL`.
2. **The message names the file and the card** - `missing: DisplaySize.swift (in2-217 not in product)`, never "test failed". **Proven on Linux**, same run (S2-S4, S13).
3. **The list form is ordered and the all-present boolean is honest** - one state per expectation, an empty list is not "all present". **Proven on Linux**, same run (S7-S10).
4. **The call site in `hosttransform-tests`** - the fenced block above. **NOT_RUN (desk)**, reason measured: `hosttransform-tests` links the whole `GorAVPlaybackCore` module, which needs `GorAVAtomics`, so the target does not build on the desk box. This row covers **claim 4 only**.

## Required surface

New file `Sources/GorAVPlaybackCore/ProductWitness.swift`: `ProductFileExpectation`, `ProductFileState` (`.present` / `.missing` / `.noRoot`), `productFileState(_:repoRoot:isReadable:)`, `productFileStates(_:repoRoot:isReadable:)`, `productFilesAllPresent(_:repoRoot:isReadable:)`.

## Tests

`files/PRODUCTWITNESS-tests.swift`, **fourteen** checks, `ALL_CHECKS_PASS n=14`: present state carries the path (S1), the message names the file (S2), the card (S3) and says "not in product" (S4), no root and empty root refuse (S5, S6), the list is ordered (S7), the all-present boolean is false when partial (S8) and true when complete (S9), an empty list is false (S10), a trailing slash does not double (S11), only probed paths are present (S12), the message uses the file name (S13), states are values (S14).

**Desk check, measured:** `ProductWitness.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=14`, zero `^FAIL`.

## Name check, run before the cut

`sh docs/bridge/precut-file-check.sh ProductWitness.swift PRODUCTWITNESS-tests.swift` -> `free`, `free`, exit 0 (rule 71).

## Definition of done

Return the new file whole, the test file whole, the witness check in `hosttransform-tests`, and the run log with `ALL_CHECKS_PASS n=14`, plus one LEDGER line for the product-witness row.
