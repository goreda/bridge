import Foundation
// in2-98 MODEL of MetalPresenterView.cueFrames (archive copy, MetalPresenter.swift:115-150), AppKit removed.
// Real code used: SubtitleTypography.swift (SafeRectangle, SubtitleBlockRect, SubtitlePositionBounds, Foundation-only).
// NOT real: the label height. AppKit's cell.cellSize(forBounds:) is replaced by an INJECTED rule (hypotheses H0, H1 below).
// INVENTED constants: view 1280x720, film = whole view, one text line = 26 pt, wrap ignored (short strings).
struct Label { var hidden: Bool; var text: String }
struct Rect: Equatable { var x, y, w, h: Double }
let bounds = Rect(x: 0, y: 0, w: 1280, h: 720)
func lineCount(_ s: String) -> Int { s.split(separator: "\n", omittingEmptySubsequences: false).count }
// H0: AppKit reports height 0 for an empty string (the worst case of 1ns-129 e2). Any non-empty string: lines * 26.
func measureH0(_ s: String) -> Double { s.isEmpty ? 0 : Double(lineCount(s)) * 26 }
// H1: AppKit reports at least one line for an empty string.
func measureH1(_ s: String) -> Double { Double(max(1, lineCount(s))) * 26 }
// cueFrames as in the archive copy; returns nil like the original (the original returns Bool from layoutCueLabels).
func cueFrames(_ labels: [Label], position: Double, measure: (String) -> Double) -> [Rect]? {
    let safe = Rect(x: bounds.x + 24, y: bounds.y + 24, w: bounds.w - 48, h: bounds.h - 48)
    guard let region = SafeRectangle(minX: safe.x - bounds.x, minY: (bounds.y + bounds.h) - (safe.y + safe.h), width: safe.w, height: safe.h) else { return nil }
    var heights = [Double]()
    for label in labels {
        if label.hidden { heights.append(0); continue }
        let m = measure(label.text)
        guard m.isFinite, m > 0 else { return nil }          // MetalPresenter.swift:127
        heights.append(m.rounded(.up))
    }
    var frames = [Rect(x: 0, y: 0, w: 0, h: 0), Rect(x: 0, y: 0, w: 0, h: 0)]
    var placedPrimary: SubtitlePlacement?
    for i in 0..<2 where heights[i] > 0 {
        guard let block = SubtitleBlockRect(minX: region.minX, minY: region.minY, width: region.width, height: heights[i]) else { return nil }
        let desired = i == 0 ? position / 100 : 0
        guard case .success(var placed) = SubtitlePositionBounds.propose(safe: region, block: block, position: desired) else { return nil }
        if i == 1, let primary = placedPrimary {
            if placed.maxY + 8 > primary.minY && placed.minY < primary.maxY + 8 {
                guard case .success(let bottom) = SubtitlePositionBounds.propose(safe: region, block: block, position: 1),
                      bottom.minY >= primary.maxY + 8 else { return nil }
                placed = bottom
            }
        }
        if i == 0 { placedPrimary = placed }
        frames[i] = Rect(x: bounds.x + placed.minX, y: bounds.y + bounds.h - (placed.minY + placed.height), w: placed.width, h: placed.height)
    }
    return frames
}
// displayCues: isHidden rule. hunk = the in2-93 PRESENTER-PROPOSED.diff rule (also hide when lines is empty).
func shown(_ lines: [String]?, hunk: Bool) -> Label {
    guard let lines else { return Label(hidden: true, text: "") }
    return Label(hidden: hunk && lines.isEmpty, text: lines.joined(separator: "\n"))   // SubtitleCue.text
}
func desc(_ f: [Rect]?) -> String {
    guard let f else { return "nil (layout refused, no frame applied to either label)" }
    return f.map { $0.h == 0 ? "-" : "h=\(Int($0.h)) y=\(Int($0.y))" }.joined(separator: " | ")
}
let cases: [(String, [String]?, [String]?)] = [
  ("C1 primary lines []", [], nil),
  ("C2 primary [\"\"]", [""], nil),
  ("C3 primary [\"   \"] (blanks)", ["   "], nil),
  ("C4 primary [\"a\",\"\"] (trailing empty line)", ["a", ""], nil),
  ("C5 primary [\"\",\"a\"] (leading empty line)", ["", "a"], nil),
  ("C6 primary [\"\",\"\"]", ["", ""], nil),
  ("C7 primary text, secondary lines []", ["hello"], []),
  ("C8 primary lines [], secondary text", [], ["hello"]),
  ("C9 both lines []", [], []),
  ("C10 control: primary text only", ["hello"], nil),
  ("C11 control: both text", ["hello"], ["world"]),
  ("C12 control: no cues", nil, nil),
]
for (name, hyp, measure) in [("H0 empty string measures 0", "H0", measureH0), ("H1 empty string measures one line", "H1", measureH1)] as [(String, String, (String) -> Double)] {
    print("== \(name)")
    for (cn, p, s) in cases {
        for hunk in [false, true] {
            let r = cueFrames([shown(p, hunk: hunk), shown(s, hunk: hunk)], position: 100, measure: measure)
            print("\(hyp) \(hunk ? "hunk" : "base") \(cn): \(desc(r))")
        }
    }
}
