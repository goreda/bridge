# 1ns-282 - the HDR panel stops reporting numbers it never measured

Block dia-20261211-2233. Module: GorAVPlaybackCore, **product file modified**. Base: gorav `1351be55` with **1ns-281 applied** (that file's sha256 `3cf3fec2190120059f121091790b2b724994d0388561bb63e25962a98d1b31ae`).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this card

Rank 19 of `BACKLOG-1NS.md`, written back when 281 was cut, and the same call-site family: `HUDStateModel.applyPhoton` still builds ten of the panel's numbers with `fallback: 0`, so a sample that carries none of them renders as a measured zero, and the HDR zone is computed from those zeros.

Read at the 281 baseline: `"hdr_pq": .num(num("photon.hdr_pq", s["hdr_pq_str"], 0, 1, 0)!)` and `let zone = pq < n(pst, "hdr_dark_thresh") ? "dark" : (pq > n(pst, "hdr_bright_thresh") ? "bright" : "mid")`. With no sample at all the panel says **`avg-pq: 0.0000 hybrid: 0.0000`** and calls the zone **`mid`** - two measurements and a judgement that were never taken.

## The rule this card pins

**A number the model does not have is not zero, and a zone guessed from a missing number is not a zone.** An absent or rejected value renders `n/a`; the zone is `unknown` unless the value and both thresholds are present. A measured zero is still a value and renders `0.00`.

## The change

The change is carried as two whole files - `files/HUDStateModel.281-baseline.swift` (`3cf3fec2…`) and `files/HUDStateModel.patched.swift` (`d3328a0d…`) - so the diff is reproducible with `diff -u` from the packet itself and a patch file with whitespace-only lines never has to sit in the repository (a unified diff carries them by construction, and `git diff --check` refuses them):

1. Ten cells move from `.num(..., 0)!` to `.optNum(..., nil)`: `hdr_vel`, `hdr_avg`, `hdr_drive`, `hdr_contrast`, `hdr_cut_thr`, `hdr_pq`, `hdr_dark_thresh`, `hdr_bright_thresh`, `ring`, `rlevel`.
2. `public static func numText(_ cell: AnyValue?, decimals: Int = 2) -> String` - the value at the given decimals, `n/a` when the cell holds none, and `n/a` for a plain `.num` cell too, because that cell was never marked as a measurement.
3. `public static func hdrZone(_ state: [String: AnyValue]?) -> String` - `dark`/`mid`/`bright` when the value and both thresholds are present and finite, `unknown` otherwise.
4. The HDR line prints `%@` through `numText` and `hdrZone`, so an unmeasured panel reads `peak: n/a nit   vel: n/a nit/s`, `avg-pq: n/a   hybrid: n/a`, `scene: unknown   ring: n/a (lvl n/a)`.

## Tests

`files/PANEL-tests.swift`, **eleven** top-level `check(...)` statements, no loop: absent renders `n/a`; a measured number renders at two decimals; four decimals on request; a plain `.num` cell renders `n/a`; a measured zero renders `0.00`; a sample without the fields leaves the cells empty; the zone is `mid` between the thresholds, `dark` below and `bright` above, `unknown` when `hdr_pq` is missing and `unknown` for no state at all. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt`, one verdict line `RECIPE_CONFORMANCE_OK` - one `@main`, nothing after the last closing brace, 5 `applyPhoton`, 5 `numText` and 5 `hdrZone` call sites matching their declarations (the defaulted `decimals:` may be omitted, which the checker now models), `num` reported as skipped because it is also an enum case. Negatives in `files/RECIPE-CONFORMANCE-NEGATIVES.txt`.

## Base and acceptance

**Compile-checked before the cut**, per the standing flow for a card that touches a product file: ops compiled the patched file in the delivery tree - `GorAVCore` rc 0, `GorAVNativeProbeKit` rc 0, `GorAVPlaybackCore` rc 0, test compile rc 0, run `ALL_CHECKS_PASS n=11`, baseline `3cf3fec2…` and patched `d3328a0d…` confirmed.

**Acceptance is the call site:** `call site: HUDStateModel.swift:165 (producer, 281) and :480-483 (consumer)`, and the ten cells at the `applyPhoton` table. The ledger row for this card carries that line, never `NOT_RUN (macOS)`.

**Delivery row:** `files/DELIVERY-ROW.tsv`, for the lab's `delivery.tsv` - the desk does not hold that file, so the row is supplied as text to be appended where it lives.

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
       PANEL-tests.swift -o .build/282-tests
LD_LIBRARY_PATH=.build ./.build/282-tests
```
