import Foundation

var passed = 0
var failed = 0
func check(_ name: String, _ condition: Bool) {
    if condition { passed += 1 } else { failed += 1; print("FAIL \(name)") }
}

let container = SafeRectangle(minX: 0, minY: 0, width: 1920, height: 1080)!

// 1-2: the mpv defaults inset the box by exactly 100 horizontally and 5 vertically.
if let margins = SubtitleMargins(x: SubtitleMargins.mpvDefaultX, y: SubtitleMargins.mpvDefaultY),
   case .success(let safe) = SubtitleMarginBox.safeRectangle(container: container, margins: margins) {
    check("the default margins inset the width by 2x100", safe.width == 1720)
    check("the default margins inset the height by 2x5", safe.height == 1070)
    check("the inset starts at the margin", safe.minX == 100 && safe.minY == 5)
    check("the inset ends inside the container", safe.maxX == 1820 && safe.maxY == 1075)
} else {
    for name in ["the default margins inset the width by 2x100",
                 "the default margins inset the height by 2x5",
                 "the inset starts at the margin",
                 "the inset ends inside the container"] { check(name, false) }
}

// 3: zero margins leave the box exactly as it was.
if let zero = SubtitleMargins(x: 0, y: 0),
   case .success(let same) = SubtitleMarginBox.safeRectangle(container: container, margins: zero) {
    check("zero margins leave the box unchanged",
          same.minX == 0 && same.minY == 0 && same.width == 1920 && same.height == 1080)
} else { check("zero margins leave the box unchanged", false) }

// 4: a container that is not at the origin keeps its offset in the inset.
if let at = SafeRectangle(minX: 10, minY: 20, width: 1920, height: 1080),
   let margins = SubtitleMargins(x: 100, y: 5),
   case .success(let offset) = SubtitleMarginBox.safeRectangle(container: at, margins: margins) {
    check("the inset carries the container's origin", offset.minX == 110 && offset.minY == 25)
} else { check("the inset carries the container's origin", false) }

// 5-6: a margin that leaves no positive area is refused, never clamped.
if let wide = SubtitleMargins(x: 960, y: 5) {
    if case .failure(.marginsConsumeBox) = SubtitleMarginBox.safeRectangle(container: container, margins: wide) {
        check("a margin that consumes the width is refused", true)
    } else { check("a margin that consumes the width is refused", false) }
} else { check("a margin that consumes the width is refused", false) }

if let tall = SubtitleMargins(x: 0, y: 540) {
    if case .failure(.marginsConsumeBox) = SubtitleMarginBox.safeRectangle(container: container, margins: tall) {
        check("a margin that consumes the height is refused", true)
    } else { check("a margin that consumes the height is refused", false) }
} else { check("a margin that consumes the height is refused", false) }

// 7-9: the raw pair refuses by name and carries the values.
check("a negative margin is not a SubtitleMargins", SubtitleMargins(x: -1, y: 5) == nil)
check("a non-finite margin is not a SubtitleMargins", SubtitleMargins(x: .infinity, y: 5) == nil)
if case .failure(.unusableMargin(let x, let y)) = SubtitleMarginBox.safeRectangle(container: container, rawX: -1, rawY: 5) {
    check("the raw pair is refused and carried", x == -1 && y == 5)
} else { check("the raw pair is refused and carried", false) }

// 10: the defaults are mpv's own numbers, not a guess.
check("the defaults are mpv's 100 and 5",
      SubtitleMargins.mpvDefaultX == 100 && SubtitleMargins.mpvDefaultY == 5)

// 11-12: the derived box composes with the placement helper: a block placed at
// the bottom stays inside the margin box, and a block wider than it is refused.
if let margins = SubtitleMargins(x: 100, y: 5),
   case .success(let safe) = SubtitleMarginBox.safeRectangle(container: container, margins: margins),
   let block = SubtitleBlockRect(minX: 700, minY: 900, width: 400, height: 120) {
    if case .success(let placement) = SubtitlePositionBounds.propose(safe: safe, block: block, position: 1) {
        check("a block placed at the bottom sits on the margin box's bottom",
              placement.maxY == safe.maxY)
    } else { check("a block placed at the bottom sits on the margin box's bottom", false) }
    let tooWide = SubtitleBlockRect(minX: 100, minY: 0, width: 1721, height: 120)!
    if case .failure(.blockTooWide) = SubtitlePositionBounds.propose(safe: safe, block: tooWide, position: 0) {
        check("a block wider than the margin box is refused", true)
    } else { check("a block wider than the margin box is refused", false) }
} else {
    check("a block placed at the bottom sits on the margin box's bottom", false)
    check("a block wider than the margin box is refused", false)
}

if passed == 0 { print("ALL_CHECKS_FAILED n=0"); exit(1) }
print("ALL_CHECKS_PASS n=\(passed)")
if failed > 0 { exit(1) }
