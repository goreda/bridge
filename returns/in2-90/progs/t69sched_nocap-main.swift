import Foundation
import GorAVSubtitles

// in2-69 (b): SubtitleSchedule issues must stay identical to the snapshot algorithm (copied below as reference()). New file.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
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

func cue(_ i: Int, _ a: Double, _ b: Double) -> SubtitleCue { SubtitleCue(index: i, startSeconds: a, endSeconds: b, lines: ["x"]) }
// hand-checked small cases
check("in2-69 (s1) empty list: no issues", SubtitleSchedule(cues: []).issues.isEmpty)
check("in2-69 (s2) one cue: no issues", SubtitleSchedule(cues: [cue(1, 0, 1)]).issues.isEmpty)
check("in2-69 (s3) back-to-back cues (touching, half-open): no overlap", SubtitleSchedule(cues: [cue(1, 0, 1), cue(2, 1, 2), cue(3, 2, 3)]).issues.isEmpty)
check("in2-69 (s4) two overlapping cues: one overlap, cue 2 over cue 1", SubtitleSchedule(cues: [cue(1, 0, 2), cue(2, 1, 3)]).issues == [.overlap(index: 2, previous: 1)])
check("in2-69 (s5) out of order and overlapping: outOfOrder first, then the overlap", SubtitleSchedule(cues: [cue(1, 5, 9), cue(2, 1, 6)]).issues == [.outOfOrder(index: 2), .overlap(index: 2, previous: 1)])
check("in2-69 (s6) nested cue overlaps its container and the neighbour before, ascending", SubtitleSchedule(cues: [cue(1, 0, 10), cue(2, 2, 3), cue(3, 2.5, 2.8)]).issues == [.overlap(index: 2, previous: 1), .overlap(index: 3, previous: 1), .overlap(index: 3, previous: 2)])
check("in2-69 (s7) equal starts overlap each other", SubtitleSchedule(cues: [cue(1, 1, 2), cue(2, 1, 2)]).issues == [.overlap(index: 2, previous: 1)])
check("in2-69 (s8) non-adjacent overlap is found", SubtitleSchedule(cues: [cue(1, 0, 10), cue(2, 11, 12), cue(3, 5, 6)]).issues == [.outOfOrder(index: 3), .overlap(index: 3, previous: 1)])
check("in2-69 (s9) a NaN time: no overlap reported, as before", SubtitleSchedule(cues: [cue(1, 0, 2), cue(2, .nan, 3)]).issues == reference([cue(1, 0, 2), cue(2, .nan, 3)]))
check("in2-69 (s10) an infinite time takes the old loop: same issues", { let l = [cue(1, 0, .infinity), cue(2, 5, 6), cue(3, -.infinity, 1)]; return SubtitleSchedule(cues: l).issues == reference(l) }())
check("in2-69 (s11) activeCue is unchanged: latest start wins", SubtitleSchedule(cues: [cue(1, 0, 10), cue(2, 4, 6)]).activeCue(at: 5)?.index == 2)
check("in2-69 (s12) cues are kept in file order", SubtitleSchedule(cues: [cue(2, 5, 6), cue(1, 0, 1)]).cues.map { $0.index } == [2, 1])
// generated lists: new schedule issues must equal the reference, kind by kind
var total = 0, lists = 0, issuesSeen = 0
for kind in 0..<kinds.count {
    var ok = true; var count = 0
    for seed in 0..<230 {
        let cues = makeCues(kind: kind, seed: UInt64(seed))
        let got = SubtitleSchedule(cues: cues, issueLimit: 1_000_000_000).issues
        let want = reference(cues)
        if got != want { ok = false }
        count += 1; lists += 1; issuesSeen += want.count
    }
    total += count
    check("in2-69 (g\(kind)) \(kinds[kind]): \(count) generated lists, issues equal the snapshot algorithm", ok)
}
check("in2-69 (g-total) \(lists) lists, \(issuesSeen) issues compared in total, at least 2000 lists", lists >= 2000 && issuesSeen > 1000)

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
