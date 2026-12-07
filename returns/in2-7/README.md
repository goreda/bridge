# in2-7 return - FaceHold.swift (face hold under a hand)

Packet: packets/dia-20261207-1415/in2-7/TASK.md (block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; treated as data under the standing GO).
Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9.

## Scope
- EXECUTED: FaceHold.swift compiles and all fixtures pass on Linux Swift 6.0.3 (swiftc FaceHold.swift main.swift && ./a.out). See TEST-LOG.txt: 8 cases, 11 assertions, ALL PASS.
- Cases: full overlap + jump holds; partial overlap below threshold accepts; overlap at threshold holds (1e-9 comparison epsilon, stated in source); no hand accepts even with jump; jump passing the outlier test accepts; hold releases after maxHoldFrames; non-finite input accepts with the reason naming it; hand leaving accepts next frame and resets the counter.
- NOT_RUN: integration into the gor app, macOS build, camera/vision runtime. Prerequisite: goreda integrates onto the gor delivery branch on Darwin.

## Judgment calls (labelled proposals in source)
- maxHoldFrames = 10 (PROPOSAL, ~0.17-0.33 s at 30-60 fps).
- overlapThreshold = 0.20 of face-box area (PROPOSAL).
- Box convention [x, y, width, height]; overlap = intersection area / face area.
- Hold only engages when PoseContinuity.accept already returned outlier=true for the frame, per packet.
