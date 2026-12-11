# 1ns-284 - the chrome panel stops naming a filter it was not told about

Block dia-20261211-2313. Module: GorAVPlaybackCore, **product file modified**. Base: gorav `1351be55` with **1ns-281, 282 and 283 applied** (that file's sha256 `100984991f2f9804bcc427a58e689bbc0fc863adc8dfcb7ecff35f32854c7b7c`).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this card

Rank 21 of `BACKLOG-1NS.md`, written back when 283 was cut, and the same family one section over - with one extra defect the others did not have. `HUDStateModel.applyChrome` builds five measured cells with `fallback: 0`, and the display computes the filter name as

```
let fi = cs.map { Int(n($0, "filter_idx")) } ?? 0
let filterName = (cs != nil && fi >= 0 && fi < names.count) ? names[fi] : "orange"
```

so a chrome sample that carries **no** `filter_idx` is shown as the filter **`orange`**. That is worse than a zero: a zero is a number nobody measured, while `orange` is a **name** the panel invented.

## The rule this card pins

**The panel does not name what it was not told.** A measured index inside the four-name table gives its name; a missing index, an index outside the table, or no state at all gives **`n/a`**. `orange` is not a safe default for "unknown" - it is a claim about which filter is running.

## The change

Carried as two whole files, `files/HUDStateModel.283-baseline.swift` (`10098499…`) and `files/HUDStateModel.patched.swift` (`0d921aa6044475291bde5da269ddd6653e40c43e9e63314dab09da1fa45a2731`):

1. Five cells move from `.num(..., 0)!` to `.optNum(..., nil)`: `filter_idx`, `filter_strength`, `contrast_amount`, `shadow_lift`, `highlight_rolloff`.
2. `public static func chromeFilterName(_ state: [String: AnyValue]?) -> String` - the name for a measured index inside the table, `n/a` otherwise.
3. The chrome line prints `%@` through `numText` and `chromeFilterName`, so an unmeasured panel reads `filter: n/a   strength: n/a`, `contrast: n/a   shadow: n/a   highlight: n/a`.

## Tests

`files/CHROME-tests.swift`, **eleven** top-level `check(...)` statements, no loop: an unmeasured `filter_idx` is empty; a measured one reaches the cell; an out-of-range one is rejected; no state names `n/a`; index 2 is `yellow`; index 9 is `n/a`; an unmeasured index is `n/a`; the four other cells are empty when absent; `strength` renders `n/a` or `12.50`; a negative contrast is a value; index 0 is `red`. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt`, one verdict line `RECIPE_CONFORMANCE_OK` - one `@main`, nothing after the last closing brace, 7 `applyChrome`, 5 `chromeFilterName` and 2 `numText` call sites matching their declarations, `num` skipped as an enum case. Negatives in `files/RECIPE-CONFORMANCE-NEGATIVES.txt`.

## Base and acceptance

**Compile-checked before the cut with `tools/check-card-compile.sh`:** `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, no diagnostics, chain `d3328a0d -> 10098499 -> 0d921aa6` confirmed.

**Acceptance is the call site:** `call site: HUDStateModel.swift:applyChrome cells (producer) and the chrome line (consumer)`.

**Delivery row:** `files/DELIVERY-ROW.tsv`. 283 and 284 are both queued behind the receipt in the delivery tree; when the row appears there is ops's business, not this card's.

## Run

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so \
       $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so \
       -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so \
       -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit $XCC Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC \
       CHROME-tests.swift -o .build/284-tests
LD_LIBRARY_PATH=.build ./.build/284-tests
```
