// returns/in2-P1 - P1 pip geometry, retargeted (TASK-v2, owner block
// dia-20261206-1755): the pure CameraPipLayout statics for
// Camera/PipLayer.swift @ blob 4c22150903531bb954006eebf5462defacddd681
// (hash-verified against TASK-v2). CoreGraphics types only; integration
// into PipLayer.swift needs NO new imports (it already imports AppKit and
// QuartzCore). r2: this file has no import line; the Linux run gets the
// CoreGraphics types from a separate LinuxShim.swift (not part of the paste-in).
//
// Amendments over the shipped enum (per TASK.md + TASK-v2):
// - frame(area:corner:aspect:topInset:) now calls clampAspect and always
//   stays inside the area for corners 0..3: the pip height is capped to
//   the vertical band (area height minus margins minus topInset, shrinking
//   width with it so the picture aspect never distorts), and the file's own
//   clamp(_:into:) runs as a safety net. The shipped formula could poke
//   outside by a point (e.g. 1440x900, notch inset 32, aspect 9:16).
// - safeArea / clampToScreens / clampAspect added as statics.
// width(area:), nearestCorner(_:area:), clamp(_:into:) are carried
// line-faithful (the file comment pins them).

enum CameraPipLayout {
    static let margin: CGFloat = 16
    /// 24 % of the overlay, 160...480 pt, never over 40 % of it (a small film-pip window keeps its picture).
    static func width(area: CGRect) -> CGFloat { min(max(160, min(480, area.width * 0.24)), area.width * 0.4) }

    /// Limits the picture aspect to 9:16 (0.5625) .. 21:9; non-finite or
    /// zero input returns 16/9.
    static func clampAspect(_ aspect: CGFloat) -> CGFloat {
        guard aspect.isFinite, aspect != 0 else { return 16.0 / 9.0 }
        return min(21.0 / 9.0, max(9.0 / 16.0, aspect))
    }

    /// Fullscreen: the area the pip may use - the menu bar and dock are out
    /// via visibleFrame, the notch band (topInset) comes off the top.
    /// In a window: the caller's frame (screenFrame) unchanged.
    static func safeArea(screenFrame: CGRect, visibleFrame: CGRect, topInset: CGFloat, fullscreen: Bool) -> CGRect {
        guard fullscreen else { return screenFrame }
        return CGRect(x: visibleFrame.minX, y: visibleFrame.minY,
                      width: visibleFrame.width, height: max(0, visibleFrame.height - topInset))
    }

    /// Keeps the whole rect inside the screen that holds most of it; with a
    /// rect between two screens it picks the larger overlap. No screens:
    /// unchanged. No overlap anywhere: clamps into the last screen (the
    /// max-by ordering keeps the last maximal) - documented default.
    static func clampToScreens(_ rect: CGRect, screens: [CGRect]) -> CGRect {
        guard let best = screens.max(by: { overlapArea(rect, $0) < overlapArea(rect, $1) }) else { return rect }
        return clamp(rect, into: best)
    }
    private static func overlapArea(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let w = min(a.maxX, b.maxX) - max(a.minX, b.minX)
        let h = min(a.maxY, b.maxY) - max(a.minY, b.minY)
        return (w > 0 && h > 0) ? w * h : 0
    }

    static func frame(area: CGRect, corner: Int, aspect: CGFloat, topInset: CGFloat = 0) -> CGRect {
        let a: CGFloat = clampAspect(aspect)
        var w: CGFloat = width(area: area)
        var h: CGFloat = w / a
        // Stay inside the area for every corner: cap the height to the band
        // (shrink the width with it; the picture aspect never distorts).
        let maxH: CGFloat = max(0, area.height - 2 * margin - topInset)
        if h > maxH { h = maxH; w = h * a }
        let left: CGFloat = area.minX + margin, right: CGFloat = area.maxX - margin - w
        let bottom: CGFloat = area.minY + margin, top: CGFloat = area.maxY - margin - topInset - h
        let f: CGRect
        switch corner {
        case 1: f = CGRect(x: left, y: bottom, width: w, height: h)
        case 2: f = CGRect(x: left, y: top, width: w, height: h)
        case 3: f = CGRect(x: right, y: top, width: w, height: h)
        default: f = CGRect(x: right, y: bottom, width: w, height: h)
        }
        return clamp(f, into: area)   // the file's own inside-the-overlay net
    }

    /// 0 bottom right, 1 bottom left, 2 top left, 3 top right.
    static func nearestCorner(_ p: CGPoint, area: CGRect) -> Int {
        switch (p.x < area.midX, p.y > area.midY) {
        case (true, false): return 1
        case (true, true): return 2
        case (false, true): return 3
        default: return 0
        }
    }
    /// A dragged frame stays inside the overlay.
    static func clamp(_ f: CGRect, into area: CGRect) -> CGRect {
        let x: CGFloat = min(max(area.minX, f.minX), area.maxX - f.width)
        let y: CGFloat = min(max(area.minY, f.minY), area.maxY - f.height)
        return CGRect(x: x, y: y, width: f.width, height: f.height)
    }
}

// MARK: - Checks (ride inside the module; run() returns failed check names)

enum CameraPipChecks {
    private static func close(_ a: CGFloat, _ b: CGFloat, _ tol: CGFloat = 0.01) -> Bool { abs(a - b) <= tol }
    private static func inside(_ f: CGRect, _ area: CGRect) -> Bool {
        f.minX >= area.minX && f.maxX <= area.maxX && f.minY >= area.minY && f.maxY <= area.maxY
    }
    static func run() -> [String] {
        var failed: [String] = []
        func check(_ cond: Bool, _ name: String) { print("\(cond ? "PASS" : "FAIL") \(name)"); if !cond { failed.append(name) } }
        let L = CameraPipLayout.self

        // Four corners on 1920x1080: w = min(max(160,min(480,460.8)),768) = 460.8, h = 259.2 (16/9).
        let area1 = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let w1 = L.width(area: area1)
        check(close(w1, 460.8), "1920x1080 width 460.8")
        let h1 = w1 / (16.0 / 9.0)
        check(L.frame(area: area1, corner: 0, aspect: 16.0/9.0) == CGRect(x: 1920-16-w1, y: 16, width: w1, height: h1), "corner0 bottom right")
        check(L.frame(area: area1, corner: 1, aspect: 16.0/9.0) == CGRect(x: 16, y: 16, width: w1, height: h1), "corner1 bottom left")
        check(L.frame(area: area1, corner: 2, aspect: 16.0/9.0) == CGRect(x: 16, y: 1080-16-h1, width: w1, height: h1), "corner2 top left")
        check(L.frame(area: area1, corner: 3, aspect: 16.0/9.0) == CGRect(x: 1920-16-w1, y: 1080-16-h1, width: w1, height: h1), "corner3 top right")

        // 1440x900 with notch inset 32: top corners clear the notch band.
        let area2 = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let w2 = L.width(area: area2) // min(max(160,345.6),576) = 345.6
        check(close(w2, 345.6), "1440x900 width 345.6")
        let h2 = w2 / (16.0 / 9.0)
        check(L.frame(area: area2, corner: 2, aspect: 16.0/9.0, topInset: 32).minY >= 900 - 16 - 32 - h2 - 0.01, "notch top left below band")
        check(close(L.frame(area: area2, corner: 3, aspect: 16.0/9.0, topInset: 32).minY, 900 - 16 - 32 - h2), "notch top right y")
        // The band-cap case: 9:16 pip on 2560x800 + inset 32 - the shipped
        // formula's h (480/0.5625 = 853.3) overflows the 736 band; now capped.
        let wide = CGRect(x: 0, y: 0, width: 2560, height: 800)
        let tall = L.frame(area: wide, corner: 3, aspect: 9.0/16.0, topInset: 32)
        check(inside(tall, wide), "tall pip stays inside 2560x800+notch")
        check(close(tall.height, 800 - 32 - 32), "tall pip height capped to band")
        check(close(tall.width, (800 - 32 - 32) * (9.0/16.0)), "tall pip width shrinks with height")
        // Ordinary tall pip (1440x900, no cap needed) stays exact.
        let tallOk = L.frame(area: area2, corner: 3, aspect: 9.0/16.0, topInset: 32)
        check(inside(tallOk, area2) && close(tallOk.height, 345.6 / (9.0/16.0)), "tall pip 1440x900 uncapped")

        // Inside-area invariant: corners x aspects x areas (incl. degenerate short-wide window).
        for area in [CGRect(x: 0, y: 0, width: 1920, height: 1080), CGRect(x: 0, y: 0, width: 1440, height: 900),
                     CGRect(x: 100, y: 50, width: 2560, height: 800), CGRect(x: 0, y: 0, width: 640, height: 480)] {
            for corner in 0...3 {
                for aspect in [9.0/16.0, 16.0/9.0, 21.0/9.0, 0.1, 10, CGFloat.nan, 0] as [CGFloat] {
                    let f = L.frame(area: area, corner: corner, aspect: aspect, topInset: 32)
                    check(inside(f, area) && f.width.isFinite && f.height.isFinite,
                          "inside area \(Int(area.width))x\(Int(area.height)) c\(corner) a\(aspect)")
                }
            }
        }

        // clampAspect bounds and fallbacks.
        check(L.clampAspect(0.5625) == 0.5625, "clampAspect 0.5625 passthrough")
        check(L.clampAspect(1.7778) == 1.7778, "clampAspect 1.7778 passthrough")
        check(L.clampAspect(2.3333) == 2.3333, "clampAspect 2.3333 passthrough")
        check(L.clampAspect(0.1) == 9.0/16.0, "clampAspect 0.1 -> 9:16")
        check(L.clampAspect(10) == 21.0/9.0, "clampAspect 10 -> 21:9")
        check(L.clampAspect(.nan) == 16.0/9.0, "clampAspect nan -> 16:9")
        check(L.clampAspect(0) == 16.0/9.0, "clampAspect zero -> 16:9")
        check(L.clampAspect(.infinity) == 16.0/9.0, "clampAspect inf -> 16:9")
        check(L.clampAspect(-3) == 9.0/16.0, "clampAspect negative -> 9:16")

        // safeArea: fullscreen removes the notch band from the visible frame;
        // windowed returns the caller's frame unchanged.
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let visible = CGRect(x: 0, y: 0, width: 1440, height: 875)
        check(L.safeArea(screenFrame: screen, visibleFrame: visible, topInset: 32, fullscreen: true)
              == CGRect(x: 0, y: 0, width: 1440, height: 843), "safeArea fullscreen")
        let win = CGRect(x: 200, y: 100, width: 960, height: 540)
        check(L.safeArea(screenFrame: win, visibleFrame: visible, topInset: 32, fullscreen: false) == win,
              "safeArea windowed unchanged")

        // clampToScreens: two side-by-side screens; larger overlap wins.
        let left = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let right = CGRect(x: 1920, y: 0, width: 1920, height: 1080)
        let mostly = CGRect(x: 1800, y: 200, width: 300, height: 200) // 120 on left, 180 on right
        let clamped = L.clampToScreens(mostly, screens: [left, right])
        check(inside(clamped, right), "larger overlap picks right screen")
        check(clamped.width == 300 && clamped.height == 200, "clamp keeps size")
        let straddle = CGRect(x: 1870, y: 200, width: 300, height: 200) // 50 left, 250 right... reversed below
        let straddle2 = CGRect(x: 1650, y: 200, width: 300, height: 200) // 270 left, 30 right
        check(inside(L.clampToScreens(straddle, screens: [left, right]), right), "straddle right")
        check(inside(L.clampToScreens(straddle2, screens: [left, right]), left), "straddle left")
        let nowhere = CGRect(x: 5000, y: 0, width: 100, height: 100)
        check(L.clampToScreens(nowhere, screens: []) == nowhere, "no screens unchanged")

        // nearestCorner on exact centre lines: x == midX -> right, y == midY -> bottom.
        check(L.nearestCorner(CGPoint(x: 960, y: 540), area: area1) == 0, "exact centre -> 0")
        check(L.nearestCorner(CGPoint(x: 959, y: 540), area: area1) == 1, "left of centre, on mid-Y -> 1")
        check(L.nearestCorner(CGPoint(x: 960, y: 541), area: area1) == 3, "on mid-X, above centre -> 3")
        check(L.nearestCorner(CGPoint(x: 959, y: 541), area: area1) == 2, "left and above -> 2")
        check(L.nearestCorner(CGPoint(x: 0, y: 0), area: area1) == 1, "bottom left point -> 1")
        check(L.nearestCorner(CGPoint(x: 1919, y: 1079), area: area1) == 3, "top right point -> 3")

        // r2: clamps at zero. Area shorter than the margins + notch: maxH would be negative.
        let squat = CGRect(x: 0, y: 0, width: 800, height: 40)
        for corner in 0...3 {
            let f = L.frame(area: squat, corner: corner, aspect: 16.0/9.0, topInset: 32)
            check(f.width >= 0 && f.height >= 0 && f.width.isFinite && f.height.isFinite, "squat area c\(corner): no negative size")
        }
        check(L.frame(area: squat, corner: 0, aspect: 16.0/9.0, topInset: 32).height == 0, "squat area: height clamps to 0")
        // safeArea: notch taller than the visible frame.
        let tiny = CGRect(x: 0, y: 0, width: 1440, height: 20)
        check(L.safeArea(screenFrame: screen, visibleFrame: tiny, topInset: 32, fullscreen: true).height == 0,
              "safeArea fullscreen: height clamps to 0")
        check(L.safeArea(screenFrame: screen, visibleFrame: visible, topInset: 32, fullscreen: true).height == 843,
              "safeArea fullscreen: normal height unchanged")
        return failed
    }
}
