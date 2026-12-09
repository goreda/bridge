import Foundation
import GorAVSubtitles
// in2-87: shapes for the sweep SubtitleSchedule (in2-83 after) vs a verbatim copy of the old O(n^2) loop (OLD).
// usage: t87 <shape> <n> <old|new>   prints one line: shape impl n issues truncated seconds peakRSS_MB
struct OLD { let count: Int
    init(cues: [SubtitleCue]) {
        var found: [SubtitleSchedule.Issue] = []
        var maxStart = -Double.infinity
        for i in 0..<cues.count {
            if cues[i].startSeconds < maxStart { found.append(.outOfOrder(index: cues[i].index)) }
            maxStart = max(maxStart, cues[i].startSeconds)
            for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds && cues[i].startSeconds < cues[j].endSeconds {
                found.append(.overlap(index: cues[i].index, previous: cues[j].index)) } }
        count = found.count }
}
func C(_ i: Int, _ s: Double, _ e: Double) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: ["x"]) }
func shape(_ name: String, _ n: Int) -> [SubtitleCue] {
    var r: [SubtitleCue] = []; r.reserveCapacity(n)
    func add(_ s: Double, _ e: Double) { r.append(C(r.count + 1, s, e)) }
    let big: Double = 1e9
    switch name {
    case "zerolen":    add(0, big); for i in 1..<n { add(Double(i), Double(i)) }
    case "inverted":   add(0, big); for i in 1..<n { add(Double(i) + 1, Double(i)) }
    case "invfail":    add(0, big); for i in 1..<n { add(Double(i), -big) }
    case "nested":     for i in 0..<n { add(Double(i), Double(2 * n - i)) }
    case "nan":        add(0, big); for i in 1..<n { add(Double.nan, Double(i)) }
    case "alt":        for i in 0..<n { if i % 2 == 0 { add(Double(i), Double(i) + 1000) } else { add(Double(i), Double(i) + 0.5) } }
    case "k140fail":   for i in 0..<140 { add(Double(i), big) }; for i in 140..<n { add(Double(i), -big) }
    case "k200fail":   for i in 0..<200 { add(Double(i), big) }; for i in 200..<n { add(Double(i), -big) }
    case "k1000fail":  for i in 0..<1000 { add(Double(i), big) }; for i in 1000..<n { add(Double(i), -big) }
    case "kn2fail":    for i in 0..<(n / 2) { add(Double(i), big) }; for i in (n / 2)..<n { add(Double(i), -big) }
    case "late140fail": for i in 0..<(n - 140) { add(Double(i) + 1000, -big) }; for i in 0..<140 { add(Double(i), big) }
    case "zerosame":   add(0, big); for _ in 1..<n { add(0, 0) }
    case "allovl":     for _ in 0..<n { add(0, 100) }
    case "disjoint":   for i in 0..<n { add(Double(i), Double(i) + 0.5) }
    default: fatalError("shape") }
    return r
}
let a = CommandLine.arguments; let name = a[1], n = Int(a[2])!, impl = a[3]
let cues = shape(name, n)
let t = Date(); var cnt = 0; var tr = false
if impl == "old" { cnt = OLD(cues: cues).count } else { let s = a.count > 4 ? SubtitleSchedule(cues: cues, issueLimit: Int(a[4])!) : SubtitleSchedule(cues: cues); cnt = s.issues.count; tr = s.issuesTruncated }
let dt = Date().timeIntervalSince(t)
var ru = rusage(); getrusage(RUSAGE_SELF.rawValue, &ru)
let secs = String(format: "%.3f", dt); let mb = String(format: "%.0f", Double(ru.ru_maxrss) / 1024)
let lim = a.count > 4 ? " limit=\(a[4])" : ""
print("\(name)\(lim)|\(impl)|\(n)|issues=\(cnt)|truncated=\(tr ? "yes" : "no")|\(secs)s|peakRSS=\(mb)MB")
