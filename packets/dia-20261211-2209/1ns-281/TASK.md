# 1ns-281 - the first card with a call site: the HUD stops reporting a peak it never measured

Block dia-20261211-2209. Module: GorAVPlaybackCore, **product file modified**. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this card exists, and why it is not a reader

The last six cards (275 to 280) each added a reader and **none of them has a caller**: `effectiveVideoRect` and `effectiveVideoGeometry` have no call sites anywhere in the closure, and `hwdec` and `idleActive` appear only in the declaration. Six green cards, zero change in the product.

This card is the opposite shape: **the change is inside a product file that is already on the wire**, and its acceptance is a call site in the product tree, not a new file beside it.

## The defect, read at the pinned base

`HUDStateModel.applyPhoton` (`Sources/GorAVPlaybackCore/HUDStateModel.swift:165`, base sha256 `56cab7c372f9077382f3f5440b3f63673274d21ae0cad1c47750b7e3214d8a04`) builds the peak cell as

```
"hdr_peak": .num(num("photon.hdr_peak", s["hdr_peak_str"], 0, 100000, 0)!),
```

so a sample that carries **no** `hdr_peak_str` produces the number `0`, and `renderState`'s HDR line (`:449` in the base, `:454`/`:459` after the patch) prints it: **`peak: 0 nit`** for a peak that was never measured. A peak of zero and no peak at all are different facts, and the HUD currently states the first when it means the second.

The model already has the right cell for "no number": `AnyValue.optNum(Double?)`, used one field away for `hint_value` (`:197`), and `on(_:_:)` (`:383`) already reads it.

## The change

`files/HUDStateModel.patch`, applied to the pinned base file (the result is carried whole as `files/HUDStateModel.patched.swift`, sha256 `82fbe2f562e5b67d0c6b9424ecc9ca0edc016cd7a29ca344ac68fc523d23afd3`):

1. `:165` the peak cell becomes `.optNum(num("photon.hdr_peak", s["hdr_peak_str"], 0, 100000, nil))` - absent stays absent, a rejected value holds last good, and nothing is invented.
2. A new `public static func peakText(_ cell: AnyValue?) -> String` renders the cell: the number when the model carries a measured one, `n/a` when it does not, and `n/a` for a `.num` cell too, because a plain `.num` in this slot means the producer never marked the value as a peak.
3. the HDR line (`:449` base, `:454`/`:459` patched) prints `peak: %@ nit` from `peakText(pst?["hdr_peak"])` - the optional chain is required, `pst` is `[String: AnyValue]?` outside the `if let` at `:430`, so the line says **`peak: n/a nit`** instead of `peak: 0 nit` when nothing was measured.

**The rule it pins:** a number the model never measured is not zero, and the display must not print one. `n/a` is the honest rendering of an absent peak; `0 nit` is a measurement claim.

## Tests

`files/HUD-tests.swift`, **eleven** top-level `check(...)` statements, no loop, against the patched module: absent cell renders `n/a`; a measured peak renders its number; a `.num` cell is not read as a peak; no cell renders `n/a`; a non-finite peak renders `n/a`; a **measured zero** renders `0`; a sample without `hdr_peak_str` leaves the cell empty rather than zero; a measured peak reaches the cell; an out-of-range peak is rejected rather than clamped to zero; a non-numeric peak is empty; hold-last-good keeps the last measured peak. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt` - one `@main`, nothing after the last closing brace, 6 `applyPhoton` and 6 `peakText` call sites matching their declarations, `RECIPE_CONFORMANCE_OK`. The check reports one **skipped** symbol: `num` is both a method and an enum case in these files, so it cannot be told apart by name - reported rather than guessed. Negatives in `files/RECIPE-CONFORMANCE-NEGATIVES.txt`.

## Base and acceptance

Base `1351be55` **plus the patch**, nothing else changed. **Predicted base red without the patch:** `peakText` as `cannot find ... in scope` and `%d` receiving a `String` argument at the HDR line.

**Acceptance is the call site, not the file:** the card is done when the patch is applied to the product file, `HUDStateModel.swift:165` produces an `.optNum` peak, `HUDStateModel.swift:454`/`:459` renders it through `peakText`, and the eleven checks pass. The ledger line for this row carries **`call site: HUDStateModel.swift:165 (producer) and :454/:459 (consumer)`**, not `NOT_RUN (macOS)`: this change is in the tree that runs, not beside it.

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
       HUD-tests.swift -o .build/281-tests
LD_LIBRARY_PATH=.build ./.build/281-tests
```
