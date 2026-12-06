# P2 mask edge (product item C3, gor's own background blur and studio light)

Issued 2026-12-06 by goreda for the architect block dia-20261206-1640. Public bridge only.

Product item: the person mask from Vision flickers at the edge between frames; blur and light levels 1..3 need a stable edge.
Target file (attached, complete): GorEffects.swift @ blob sha e2f6b47de127b2a72dcd52047c196181ba552c2c (goreda/instinct, branch mac-source-sync-20261103, commit 9ed090b0, path archive/gor/Sources/gor/Camera/GorEffects.swift). Read class CameraGorEffects and where it builds the mask.

Return pure functions on Float buffers, no new imports (Foundation only):
- struct MaskSmoother { init(width: Int, height: Int); mutating func step(_ mask: [Float]) -> [Float]; mutating func reset() }
  Temporal EMA plus hysteresis: a pixel turns on above 0.55 and off below 0.45; alpha 0.6 for slow change, alpha 0.9 when the mean absolute change of the frame exceeds 0.08 (fast move, follow the person).
- static func featherRadius(level: Int, width: Int) -> Float
  level 1..3 gives about 0.4, 0.8, 1.4 percent of width, never below 1 pixel; level outside 1..3 returns 0.

Tests to return: fixture vectors on a 16x16 mask for still, slow move (1 px per frame), fast move (4 px per frame), 30 frames each, with the expected flicker count (number of pixels that change state more than twice) and the final mask. Fixtures as Swift array literals plus a function run() -> [String] of failed checks.
Done = tests pass + no new imports. Return as one Swift file under returns/in2-P2/.
