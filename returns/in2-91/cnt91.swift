import Foundation
import GorAVSubtitles
// in2-91 timings of the patched module: cnt91 <shape> <n> [imax]. Shapes: disjoint, chain, allovl, nested, nan, invfail, zerolen.
func C(_ i: Int, _ s: Double, _ e: Double) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: ["x"]) }
let a = CommandLine.arguments; let shape = a[1], n = Int(a[2])!
var cues: [SubtitleCue] = []
for i in 0..<n { switch shape {
    case "disjoint": cues.append(C(i + 1, Double(i), Double(i) + 0.5))
    case "chain": cues.append(C(i + 1, Double(i), Double(i) + 2.5))
    case "allovl": cues.append(C(i + 1, 0, 100))
    case "nested": cues.append(C(i + 1, Double(i), Double(2 * n - i)))
    case "nan": cues.append(i == 0 ? C(1, 0, 1e9) : C(i + 1, .nan, Double(i)))
    case "invfail": cues.append(i == 0 ? C(1, 0, 1e9) : C(i + 1, Double(i), -1e9))
    default: cues.append(i == 0 ? C(1, 0, 1e9) : C(i + 1, Double(i), Double(i))) } }
func tm<T>(_ f: () -> T) -> (T, String) { let t = Date(); let r = f(); return (r, String(format: "%.3fs", Date().timeIntervalSince(t))) }
if a.count > 3 && a[3] == "imax" {
    let (r, t) = tm { SubtitleSchedule(cues: cues, issueLimit: Int.max) }
    print("\(shape)|\(n)|issueLimit Int.max|issues=\(r.issues.count) truncated=\(r.issuesTruncated)|\(t)")
} else {
    let (c, t) = tm { SubtitleSchedule(cues: cues).issueCount }
    let expect: String = shape == "allovl" ? " (n(n-1)/2 = \(n * (n - 1) / 2))" : shape == "disjoint" || shape == "nan" || shape == "invfail" ? " (expected 0)" : shape == "nested" ? " (n(n-1)/2 = \(n * (n - 1) / 2))" : ""
    print("\(shape)|\(n)|issueCount=\(c)\(expect)|\(t)")
}
