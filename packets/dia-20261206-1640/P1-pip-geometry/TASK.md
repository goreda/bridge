# P1 pip geometry (product item C2, camera pip in the player window corners)

Issued 2026-12-06 by goreda for the architect block dia-20261206-1640. Public bridge only; no private repo is needed.

Product item: the camera pip window sits in a corner of the player window and snaps to the nearest corner after a drag.
Target file (attached, complete): Pip.swift @ blob sha e2236bea81f732c1e6a979f9f8d992b0edcc505c (goreda/instinct, branch mac-source-sync-20261103, commit 9ed090b0, path archive/gor/Sources/gor/Camera/Pip.swift). Read class CameraPipWindow: cornerFrame and nearestCorner.

Add, as pure functions with no new imports (CoreGraphics types only, what the file already imports):
- static func safeArea(screenFrame: CGRect, visibleFrame: CGRect, topInset: CGFloat, fullscreen: Bool) -> CGRect
  In fullscreen it removes the menu bar and the notch band (topInset); in a window it returns the window frame unchanged.
- static func clampToScreens(_ rect: CGRect, screens: [CGRect]) -> CGRect
  Keeps the whole rect inside the screen that holds most of it; with a rect between two screens it picks the larger overlap.
- static func clampAspect(_ aspect: CGFloat) -> CGFloat
  Limits the picture aspect to 9:16 (0.5625) .. 21:9 (2.3333); non-finite or zero input returns 16/9.
- cornerFrame must call clampAspect and stay inside the area for every corner 0..3.

Tests to return: enum CameraPipChecks { static func run() -> [String] } returning the failed check names (empty = pass). At least: four corners on 1920x1080, 1440x900 with notch inset 32, two side-by-side screens, aspects 0.5625, 1.7778, 2.3333, 0.1, 10, nan; nearestCorner on exact centre lines.
Done = tests pass + no new imports. Return the new functions and CameraPipChecks as one Swift file under returns/in2-P1/.
