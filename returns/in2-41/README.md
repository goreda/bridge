# in2-41 WireDrawList.swift (LAB-BOARD last read 14:59 UTC, bridge tip e708a520)
EXECUTED (Linux swiftc 6.0.3): 18 PASS, 0 FAIL; fixtures: empty (2), stamps only (3), fill only (3), both (3), stable order, equal depth, dropped triangles (2), dropped stamps, count identity on 9 input combinations, non-permutation drawOrder.
Build: swiftc WireStroker WireGlyphRun MeshTriangles TriangleShade WireFrameFill StampQuads WireDrawList main (inputs: in2-38 fill, in2-23 run/stroker/mesh, in2-22 shade, in2-31 quads).
Output: items in order = mesh triangles by fill drawOrder (back to front), then stamps in run order. Item = kind, sourceIndex, vertices, indices, brightness (mesh) or weight (stamp), label.
Item table for the real 8-triangle mesh table (ring layout, z rising) plus 5 stamps: test.log.
NOT_RUN: any drawing; Darwin.
Judgment calls (flag, not decided): back-facing/unlit triangles kept with brightness 0; a drawOrder that is not a permutation falls back to table order; triangle dropped only for missing/non-finite role or brightness. Mesh vertices are in the positions given, stamp vertices in view coords as StampQuads.
