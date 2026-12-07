# in2-10 return - WireStroker.swift (font-derived wireframe stroker geometry)

Packet: packets/dia-20261207-1415/in2-10/TASK.md (block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; treated as data under the standing GO).
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9.

## Scope
- EXECUTED: WireStroker.swift compiles and all fixtures pass on Linux Swift 6.0.3 (swiftc WireStroker.swift main.swift && ./a.out). See TEST-LOG.txt: 15 assertions ALL PASS plus the printed stamp table.
- Cases: horizontal, vertical, 45 degree and reversed segments each cover p0..p1 end to end within 1e-9 (length, midpoint, axis direction checked); reference rotations and scales verified (horizontal rot -pi/2, vertical rot 0, 45 deg rot -pi/4); nil for zero-length, non-finite, zero lineWidth and non-positive glyph metrics; axis mapping endpoints (w=0 -> min, w=1 -> max), rest weight 0.2 -> 260 on a 100...900 axis, clamped outside 0...1, monotonic, nil on non-finite.
- NOT_RUN: CoreText glyph lookup, AppKit drawing, variable-font instantiation, app integration. Prerequisite: goreda does the macOS drawing step on Darwin.

## Judgment calls
- Stamp convention documented in source: glyph box centered at the segment midpoint, rotation from the glyph's vertical axis to the segment direction, scaleLength = segment length / glyph height, scaleWidth = lineWidth / glyph width.
- Weight range 0...1 clamped per the packet (WireWeight values are already in 0...1; rest is 0.2).
