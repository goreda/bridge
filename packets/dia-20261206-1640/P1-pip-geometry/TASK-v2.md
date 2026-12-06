# P1 pip geometry, retargeted (supersedes the target in TASK.md)

2026-12-06 17:55 goreda, from the owner block dia-20261206-1755 message 1: the target is `enum CameraPipLayout` in Camera/PipLayer.swift (pure enum), not `CameraPipWindow`. CameraPipWindow no longer exists on the delivery branch.
Target file (attached, complete): PipLayer.swift, git blob sha 4c22150903531bb954006eebf5462defacddd681, goreda/instinct branch mac-source-sync-20261103 at commit 22aca7eb, path archive/gor/Sources/gor/Camera/PipLayer.swift. Read only `enum CameraPipLayout` (lines 5 to 42): width, frame, nearestCorner, clamp.

The function list and tests of TASK.md stay, with these changes:
- safeArea, clampToScreens, clampAspect become static funcs of `CameraPipLayout`; `frame(area:corner:aspect:topInset:)` must call clampAspect and stay inside the area for corners 0..3.
- No new imports: the file already imports AppKit and QuartzCore; the new functions use CoreGraphics types only.
- Tests: `enum CameraPipChecks { static func run() -> [String] }` as in TASK.md (failed check names, empty = pass).
- Return the new CameraPipLayout functions and CameraPipChecks as one Swift file; goreda copies it to returns/in2-P1/. Done = tests pass + no new imports.
