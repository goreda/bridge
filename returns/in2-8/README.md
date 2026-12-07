# in2-8 return - HandDepthStyle.swift (hand with depth cues)

Packet: packets/dia-20261207-1415/in2-8/TASK.md (block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; treated as data under the standing GO).
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9.

## Scope
- EXECUTED: HandDepthStyle.swift compiles and all fixtures pass on Linux Swift 6.0.3 (swiftc HandDepthStyle.swift main.swift && ./a.out). See TEST-LOG.txt: 8 cases, ALL PASS, plus the printed width/alpha table for z = -1, 0, 1.
- Cases: monotonic width and alpha in z; bounds hold exactly at extreme z (clamped, no rounding past the clamp); a missing joint breaks the chain like today (index chain yields only bone 7-8 when indexPIP drops); z-less input reproduces today's flat style exactly (22 bones, width 0.00125, alpha 1.0, matching WireWeight.lineWidth(2*0.0025/4)); palm polygon has no repeated index, is closed, and keeps a consistent winding (CCW by signed area, mirrored input reordered to match); a missing palm joint returns nil like a broken chain.
- NOT_RUN: integration into the gor app, macOS rendering, Vision z supply. Prerequisite: goreda integrates onto the gor delivery branch on Darwin; the product currently supplies no per-joint z, so all-z-nil keeps today's flat look by construction.

## Judgment calls (labelled PROPOSAL in source)
- z convention: larger z = farther; style range zNear=0, zFar=1 (PROPOSAL); clamps outside.
- Style bounds: nearWidth 0.003125 (2.5x flat), farWidth 0.000625 (0.5x flat), nearAlpha 1.0, farAlpha 0.4 (PROPOSALS).
- HandJoint 21-joint order restated as names (Vision order) since HandJoint lives outside the shipped files.
- Palm polygon winding: counterclockwise by signed area in the input coordinate space.
