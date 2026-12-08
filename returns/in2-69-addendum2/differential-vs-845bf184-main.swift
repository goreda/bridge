import Foundation
import GorAVSubtitles
struct Rng { var s: UInt64
    mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
let kinds = ["back-to-back sorted", "sorted with random overlaps", "shuffled random", "equal starts", "duplicate identical times", "nested", "zero-length (constructed)", "negative times", "integer grid (ties and touching)", "contains NaN", "contains infinity"]
func makeCues(kind: Int, seed: UInt64) -> [SubtitleCue] {
    var r = Rng(s: seed &* 7919 &+ UInt64(kind) &* 104729)
    let n = r.int(10) == 0 ? 200 + r.int(300) : r.int(40)
    var spans: [(Double, Double)] = []
    var t = 0.0
    for k in 0..<n {
        switch kind {
        case 0: spans.append((t, t + 1)); t += 1
        case 1: let len = 0.5 + r.unit() * 4; spans.append((t, t + len)); t += r.unit() * 3
        case 2: let a = r.unit() * 100; spans.append((a, a + 0.01 + r.unit() * 6))
        case 3: spans.append((10, 10 + 0.01 + r.unit() * 8))
        case 4: spans.append(k % 3 == 0 ? (1, 2) : (spans.last ?? (1, 2)))
        case 5: spans.append((Double(k), Double(2 * n - k) + 1))
        case 6: let a = Double(r.int(12)); spans.append((a, r.int(3) == 0 ? a : a + Double(r.int(4))))
        case 7: let a = -50 + r.unit() * 60; spans.append((a, a + 0.1 + r.unit() * 5))
        case 8: let a = Double(r.int(20)); spans.append((a, a + Double(1 + r.int(4))))
        case 9: let a = r.unit() * 30; spans.append(r.int(6) == 0 ? (.nan, a + 1) : (r.int(9) == 0 ? (a, .nan) : (a, a + 1 + r.unit() * 3)))
        default: let a = r.unit() * 30; spans.append(r.int(7) == 0 ? (-.infinity, a) : (r.int(7) == 0 ? (a, .infinity) : (a, a + 1 + r.unit() * 3)))
        }
    }
    // index values: mostly 1...n, sometimes duplicated or shuffled, to check that the reported index is the cue's own
    return spans.enumerated().map { (k, sp) in SubtitleCue(index: r.int(5) == 0 ? 1 + r.int(5) : k + 1, startSeconds: sp.0, endSeconds: sp.1, lines: ["x\(k)"]) }
}
func describe(_ s: SubtitleSchedule) -> String {
    s.issues.map { i -> String in switch i { case .outOfOrder(let a): return "O\(a)"; case .overlap(let a, let b): return "V\(a)<\(b)" } }.joined(separator: ",")
}
func reference(_ cues: [SubtitleCue]) -> [SubtitleSchedule.Issue] {   // the snapshot algorithm, verbatim
    var found: [SubtitleSchedule.Issue] = []
    var maxStart = -Double.infinity
    for i in 0..<cues.count {
        if cues[i].startSeconds < maxStart { found.append(.outOfOrder(index: cues[i].index)) }
        maxStart = max(maxStart, cues[i].startSeconds)
        for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds && cues[i].startSeconds < cues[j].endSeconds {
            found.append(.overlap(index: cues[i].index, previous: cues[j].index))
        }
    }
    return found
}

var lists = 0, exact = 0, prefixOK = 0, totalOK = 0, bad = 0, over64 = 0
var firstBad = ""
for kind in 0..<kinds.count { for seed in 0..<230 {
    let cues = makeCues(kind: kind, seed: UInt64(seed))
    let s = SubtitleSchedule(cues: cues); let want = reference(cues)
    lists += 1
    if want.count > 64 { over64 += 1 }
    let pre = Array(want.prefix(64))
    let a = s.issues == want, b = s.issues == pre, c = s.issueTotal == want.count
    if a { exact += 1 }; if b { prefixOK += 1 }; if c { totalOK += 1 }
    if !(b && c) { bad += 1; if firstBad.isEmpty { firstBad = "K\(kind) S\(seed) n=\(cues.count) got \(s.issues.count)/\(s.issueTotal) want \(want.count)" } }
}}
print("lists \(lists); lists with more than 64 reference issues \(over64); issues == full reference \(exact); issues == first 64 of reference \(prefixOK); issueTotal == reference count \(totalOK); lists failing prefix or total \(bad) \(firstBad)")
