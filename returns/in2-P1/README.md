# returns/in2-P1 — P1 pip geometry, retargeted (TASK-v2, owner block dia-20261206-1755)

One Swift file: `CameraPipLayout.swift` — the pure CameraPipLayout statics
for Camera/PipLayer.swift, plus CameraPipChecks inside the same file.
Target file hash-verified against TASK-v2: PipLayer.swift blob
4c22150903531bb954006eebf5462defacddd681 (git hash-object match).
- Carried line-faithful (the file comment pins them): width(area:),
  nearestCorner(_:area:), clamp(_:into:).
- Added: clampAspect (9:16..21:9, non-finite/zero -> 16/9), safeArea
  (fullscreen: visibleFrame minus the topInset notch band off the top;
  windowed: the caller's frame unchanged), clampToScreens (larger overlap
  wins; empty -> unchanged; no overlap anywhere -> clamps into the last
  screen, documented default from max-by ordering).
- Amended: frame(area:corner:aspect:topInset:) calls clampAspect and stays
  inside the area for corners 0..3: height capped to the band (area height
  - margins - topInset, width shrinks with it so the picture aspect never
  distorts), plus the file's own clamp(_:into:) as the safety net. The
  shipped formula could poke outside (e.g. 9:16 pip on 2560x800 + notch 32:
  h would be 853 in a 736 band).

Imports: the return file imports Foundation only (CoreGraphics types are
Foundation-reexported on Darwin). Integration into PipLayer.swift needs NO
new imports (it already imports AppKit + QuartzCore). main.swift is the
Linux harness entry point only. shim.swift is a LINUX TEST SHIM, not part
of the return: CGPoint/CGSize/CGRect stand-ins (CGFloat itself comes from
Foundation on both platforms) so the pure logic executes on Linux.

Scope:
- EXECUTED on Swift 6.0.3 Linux x86_64, -O: all checks pass, exit 0
  (test.log): four corners on 1920x1080, 1440x900 with notch inset 32,
  band-cap case (2560x800 + inset 32, height capped + width shrink),
  inside-area invariant sweep (4 areas x 4 corners x 7 aspects incl. nan/0,
  112 combos), clampAspect bounds and fallbacks, safeArea fullscreen and
  windowed, clampToScreens both straddle directions + empty, nearestCorner
  on exact centre lines.
- Mac/AppKit integration (CameraPipView placement): NOT_RUN — named
  prerequisite: Darwin toolchain; goreda copies the file in.
