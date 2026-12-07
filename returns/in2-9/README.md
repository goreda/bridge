# in2-9 return - MeshTriangles.swift (fixed mesh triangle table + audit)

Packet: packets/dia-20261207-1415/in2-9/TASK.md (block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; treated as data under the standing GO).
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9.

## Scope
- EXECUTED: MeshTriangles.swift compiles and all fixtures pass on Linux Swift 6.0.3 (swiftc MeshTriangles.swift main.swift && ./a.out). See TEST-LOG.txt: 7 assertions ALL PASS; triangle list, degree table, and violation lists printed by the one command.
- Derived today: 69 edges, 8 triangle faces (C1-LB0-LEl, C1-LEb-LEl, C2-CL-OD0, C3-OD1-OD2, C4-CR-OD3, C5-RB3-REr, C5-REb-REr, LB3-NT-RB0).
- Invariants that HOLD (asserted): each edge in at most 2 triangles; no nose-mouth edge; mirror map is an involution and preserves the role set.
- Invariants that DO NOT hold (listed as data, edge table NOT edited): 5 of 8 triangles lack their mirror (the eye-corner triangles attach to the inner brow on the left and the outer brow on the right; the brow-bridge triangle LB3-NT-RB0 has no LB0-NT-RB3), and 11 edges lack their mirror. Degree table printed; mirrored pairs with unequal degree (LB0:3 vs RB0:4, LB1:3 vs RB1:2, LB2:2 vs RB2:3, LB3:4 vs RB3:3) are the same asymmetry.
- NOT_RUN: any fill/shade drawing step, app integration, macOS rendering. Prerequisite: goreda decides whether the asymmetry is intended and integrates onto the gor delivery branch.

## Judgment calls
- Edge table restated verbatim from Wireframe.swift meshEdgeNames as data (packet: derive from the approved edge table, do not edit it).
- Mirror mapping per the packet: C q <-> C 6-q, LB <-> RB, LE <-> RE, OU/OD q <-> 3-q, IU/ID 0 <-> 1, IL <-> IR, NL <-> NR, CL <-> CR.
- Asymmetry counts are asserted as today's observed values (5 triangles, 11 edges) so a deliberate edge-table fix changes the test loudly rather than silently passing.
