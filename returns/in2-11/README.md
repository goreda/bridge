# in2-11 return - WireFitFixtures.swift (film-frame fit versus cover fixtures)

Packet: packets/dia-20261207-1415/in2-11/TASK.md (block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; treated as data under the standing GO).
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9. NO product edit.

## Scope
- EXECUTED: WireFitFixtures.swift compiles and all fixtures pass on Linux Swift 6.0.3 (swiftc WireFitFixtures.swift main.swift && ./a.out). See TEST-LOG.txt: 22 assertions ALL PASS, printed rect/aspect/fit/cover table.
- Fixtures: the two owner-log chrome rects (498.4x487.2 -> fit 498.4x280.35, cover 866.13x487.2 extending x to -183.87; 1017.6x837.1 -> fit 1017.6x572.4, cover 1488.18x837.1 extending x to -235.29, hand-computed and matching the owner's log line), a 16:9 rect (fit == cover == rect), tall and wide extremes, and degenerate inputs (zero/negative/non-finite sizes, non-finite/zero aspect) which return the rect unchanged per the guard.
- REPORT lines: cover(aspect, rect) always contains rect: YES. Centre never moves (fit and cover): YES. No input where cover is smaller than the rect on an axis.
- The fit values for the two owner-log rects reproduce the owner's log (498.4x280.3, 1017.6x572.4) within 1e-6, confirming the functions behave as evidenced.
- NOT_RUN: the macOS overlay drawing path, crop-fit target_x/y tracking check (flagged in the product comment as "check after the next test"), app integration. Prerequisite: Darwin run by goreda.

## Judgment calls
- fit/cover restated verbatim against a Foundation-only Rect (CoreGraphics is Darwin-only); logic identical to Wireframe.swift lines 247-267.
- Tolerances stated per fixture: 1e-6 on computed film/extreme values, 1e-9 on the 16:9 identity, 1e-12 on degenerate pass-through; nan compared as nan==nan.
