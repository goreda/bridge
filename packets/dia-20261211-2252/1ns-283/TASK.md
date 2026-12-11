# 1ns-283 - the grain panel stops reporting numbers it never measured

Block dia-20261211-2252. Module: GorAVPlaybackCore, **product file modified**. Base: gorav `1351be55` with **1ns-281 and 1ns-282 applied** (that file's sha256 `d3328a0d7fe5f3e8cc1e88e32a7471e54d26c90548644e7ec52647c22b32eec7`).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this card

Rank 20 of `BACKLOG-1NS.md`, written back when 282 was cut: the same defect one section over. `HUDStateModel.applyGrain` builds eight measured cells with `fallback: 0`, and the size line prints `n(s, "size_base")` through `%.2f`, so a grain sample that carries no `size_base_str` renders **`base size: manual (0.00)`** - a measurement of zero for a panel that measured nothing.

## The rule this card pins

**A measured cell is empty when it was not measured, and a default is not an absence.** Eight cells become `.optNum(..., nil)`; `size_trim` is **left alone** at `.num(..., 1)` because `1` there is the neutral multiplier the model chooses, not a reading - turning it into an absence would be the same error in the other direction, and the test pins that difference.

## The change

Carried as two whole files, `files/HUDStateModel.282-baseline.swift` (`d3328a0d…`) and `files/HUDStateModel.patched.swift` (`100984991f2f9804bcc427a58e689bbc0fc863adc8dfcb7ecff35f32854c7b7c`), so the diff is reproducible from the packet with `diff -u`:

1. Eight cells move from `.num(..., 0)!` to `.optNum(..., nil)`: `amount`, `fps`, `size_base`, `hue`, `source_h`, `output_h`, `coefficient`, `strength_base`.
2. The size line renders the cell through `HUDStateModel.numText` with `%@`: `base size: manual (%@)` and `base size: %@ (measured x%.3f)`, so an unmeasured size reads **`base size: manual (n/a)`**.
3. `size_trim`, `hint_value`, `strength_k`, `render_density` and the bool/str cells are untouched.

## Tests

`files/GRAIN-tests.swift`, **eleven** top-level `check(...)` statements, no loop: an unmeasured `size_base` is empty; a measured one reaches the cell; an out-of-range one is rejected rather than clamped; the empty cell renders `n/a`; the measured one renders its number; `hue` reaches the cell; `amount`/`coefficient`/`strength_base` are empty when absent; `source_h`/`output_h` are empty; `fps` is empty; **`size_trim` keeps its default of `1`**; `hint_value` is unchanged. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt`, one verdict line `RECIPE_CONFORMANCE_OK` - one `@main`, nothing after the last closing brace, 4 `applyGrain` and 2 `numText` call sites matching their declarations, `num` reported as skipped because it is also an enum case. Negatives in `files/RECIPE-CONFORMANCE-NEGATIVES.txt`.

## Base and acceptance

**Compile-checked before the cut:** ops ran the recipe by hand and with `tools/check-card-compile.sh`, both printing `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11` with zero diagnostic lines; the chain was confirmed (`d3328a0d` in the delivery tree, `10098499` patched).

**Acceptance is the call site:** `call site: HUDStateModel.swift:191-202 (producer) and the grain size line (consumer)`.

**Delivery row:** `files/DELIVERY-ROW.tsv`, for the lab's `delivery.tsv`.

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
       GRAIN-tests.swift -o .build/283-tests
LD_LIBRARY_PATH=.build ./.build/283-tests
```
