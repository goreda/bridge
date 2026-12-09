import Foundation
import GorAVSubtitles
// in2-83: differential of the sweep SubtitleSchedule (after) against a verbatim copy of the old O(n^2) code (OLD), plus timings.
// Modes: (none) differential on the "after" module; "big N" and "ovl N" timings, also buildable against "before" (only uses init(cues:)).
struct OLD {
    let issues: [SubtitleSchedule.Issue]
    init(cues: [SubtitleCue]) {
        var found: [SubtitleSchedule.Issue] = []
        var maxStart = -Double.infinity
        for i in 0..<cues.count {
            if cues[i].startSeconds < maxStart { found.append(.outOfOrder(index: cues[i].index)) }
            maxStart = max(maxStart, cues[i].startSeconds)
            for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds
                    && cues[i].startSeconds < cues[j].endSeconds {
                found.append(.overlap(index: cues[i].index, previous: cues[j].index))
            }
        }
        issues = found
    }
}
func C(_ i: Int, _ s: Double, _ e: Double) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: ["x"]) }
struct RNG { var s: UInt64; mutating func next() -> UInt64 { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) } }
final class Ex: @unchecked Sendable { var imax = 0, imaxDiff = 0, negDiff = 0, big1Diff = 0, cnt = 0, cntDiff = 0 }
let ex = Ex()
let args = CommandLine.arguments
func tm(_ id: String, _ what: String, _ f: () -> String) { let t = Date(); let r = f(); print(String(format: "T|%@ | %@ | %@ | %.3fs", id, what, r, Date().timeIntervalSince(t))) }
if args.count > 2 && args[1] == "big" { let n = Int(args[2])!; let cues = (0..<n).map { C($0 + 1, Double($0), Double($0) + 0.5) }
    tm("B01", "SubtitleSchedule(cues:) n=\(n) disjoint", { let s = SubtitleSchedule(cues: cues); return "issues=\(s.issues.count)" }); exit(0) }
if args.count > 2 && args[1] == "chain" { let n = Int(args[2])!; let cues = (0..<n).map { C($0 + 1, Double($0), Double($0) + 2.5) }
    tm("B04", "SubtitleSchedule(cues:) n=\(n) chain (each cue overlaps its 2 neighbours before it)", { let s = SubtitleSchedule(cues: cues); return "issues=\(s.issues.count)" }); exit(0) }
if args.count > 2 && args[1] == "ovl" { let n = Int(args[2])!; let cues = (0..<n).map { C($0 + 1, 0, 100) }
    tm("B02", "SubtitleSchedule(cues:) n=\(n) ALL overlapping", { let s = SubtitleSchedule(cues: cues); return "issues=\(s.issues.count)" }); exit(0) }
#if AFTER
if args.count > 2 && args[1] == "ovl-lim" { let n = Int(args[2])!; let cues = (0..<n).map { C($0 + 1, 0, 100) }
    tm("B03", "after: n=\(n) ALL overlapping, default cap", { let s = SubtitleSchedule(cues: cues); return "issues=\(s.issues.count) truncated=\(s.issuesTruncated) first=\(s.issues.first.map { "\($0)" } ?? "-")" }); exit(0) }
#endif
// ---- differential (after module only) ----
let vals: [Double] = [0, 0, 1, 1, 2, 3, 3, 5, 5, 8, 10, -1, -5, 1.5, 2.5, 1e9, -1e9, .infinity, -.infinity, .nan]
nonisolated(unsafe) var rng = RNG(s: 0x9E3779B97F4A7C15)
nonisolated(unsafe) var overCap = 0, belowCapDiffs = 0
nonisolated(unsafe) var lists = 0, diffs = 0, truncatedSeen = 0, capDiffs = 0, capRuns = 0, withNaN = 0, nonEmptyIssues = 0
nonisolated(unsafe) var kinds: [String: Int] = [:]
func check(_ cues: [SubtitleCue], _ kind: String) {
    lists += 1; kinds[kind, default: 0] += 1
    if cues.contains(where: { $0.startSeconds.isNaN || $0.endSeconds.isNaN }) { withNaN += 1 }
    let old = OLD(cues: cues).issues
    if !old.isEmpty { nonEmptyIssues += 1 }
    let new = SubtitleSchedule(cues: cues)           // default cap 10000
    if old.count > 10000 { overCap += 1 }
    // in2-91 extras (patched module only)
    ex.imax += 1
    let full = SubtitleSchedule(cues: cues, issueLimit: Int.max)
    if full.issues != old || full.issuesTruncated { ex.imaxDiff += 1; if ex.imaxDiff <= 5 { print("IMAXDIFF \(kind) n=\(cues.count)") } }
    let neg = SubtitleSchedule(cues: cues, issueLimit: -3), minn = SubtitleSchedule(cues: cues, issueLimit: Int.min)
    if !neg.issues.isEmpty || neg.issuesTruncated != !old.isEmpty || !minn.issues.isEmpty || minn.issuesTruncated != !old.isEmpty { ex.negDiff += 1 }
    let big1 = SubtitleSchedule(cues: cues, issueLimit: Int.max - 1)
    if big1.issues != old || big1.issuesTruncated { ex.big1Diff += 1 }
    ex.cnt += 1
    if SubtitleSchedule(cues: cues).issueCount != old.count { ex.cntDiff += 1; if ex.cntDiff <= 5 { print("CNTDIFF \(kind) n=\(cues.count) old=\(old.count) got=\(SubtitleSchedule(cues: cues).issueCount)") } }
    let expectNew = Array(old.prefix(10000))
    if new.issues != expectNew || new.issuesTruncated != (old.count > 10000) { diffs += 1; if diffs <= 5 { print("DIFF \(kind) n=\(cues.count)") } }
    if old.count <= 10000 && new.issues != old { belowCapDiffs += 1 }
    // capped runs: old truncated to the cap must equal new, for several caps including 0, 1 and exact-size
    for cap in [0, 1, 2, 3, 7, old.count - 1, old.count, old.count + 1] where cap >= 0 {
        capRuns += 1
        let s = SubtitleSchedule(cues: cues, issueLimit: cap)
        let expect = Array(old.prefix(cap))
        if s.issues != expect || s.issuesTruncated != (old.count > cap) { capDiffs += 1; if capDiffs <= 5 { print("CAPDIFF \(kind) n=\(cues.count) cap=\(cap)") } }
        if s.issuesTruncated { truncatedSeen += 1 }
    }
}
for k in 0..<6000 {   // random lists from the value grid (equal times, zero length, inverted, nested, touching, NaN, inf)
    let n = rng.int(41); var cues: [SubtitleCue] = []
    for i in 0..<n { cues.append(C(rng.int(4) == 0 ? rng.int(5) : i + 1, vals[rng.int(vals.count)], vals[rng.int(vals.count)])) }
    check(cues, "grid")
    _ = k
}
for _ in 0..<3000 {   // ordered-ish, finite: start ascending with random length (touching, nested, zero length)
    let n = rng.int(60); var t = 0.0; var cues: [SubtitleCue] = []
    for i in 0..<n { t += Double(rng.int(4)); cues.append(C(i + 1, t, t + Double(rng.int(6)))) }
    check(cues, "ascending")
}
for _ in 0..<1500 {   // reversed
    let n = rng.int(50); var t = 100.0; var cues: [SubtitleCue] = []
    for i in 0..<n { t -= Double(rng.int(4)); cues.append(C(i + 1, t, t + Double(rng.int(6)))) }
    check(cues, "reversed")
}
for _ in 0..<1500 {   // nested and all-equal
    let n = rng.int(40); var cues: [SubtitleCue] = []
    for i in 0..<n { let w = Double(n - i); cues.append(C(i + 1, rng.int(3) == 0 ? 0 : Double(i) / 2, rng.int(3) == 0 ? 100 : 50 + w)) }
    check(cues, "nested")
}
for _ in 0..<1000 {   // larger random (up to 400), finite
    let n = 100 + rng.int(300); var cues: [SubtitleCue] = []
    for i in 0..<n { let s = Double(rng.int(2000)) / 10; cues.append(C(i + 1, s, s + Double(rng.int(300)) / 10)) }
    check(cues, "large")
}
check([], "empty"); check([C(1, 0, 1)], "single"); check([C(1, 0, 1), C(1, 0, 1), C(1, 0, 1)], "duplicate-index-equal")
print("lists=\(lists) kinds=\(kinds.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ","))")
print("lists with a NaN time=\(withNaN), lists with at least one issue=\(nonEmptyIssues)")
print("lists whose old issue list exceeds the default cap 10000: \(overCap); lists at or below the cap: \(lists - overCap), of which differ from old (content or order): \(belowCapDiffs)")
print("default-cap differences vs old.prefix(10000) incl. truncated flag = \(diffs)")
print("capped runs=\(capRuns) (truncated outcomes seen=\(truncatedSeen)), differences from old.prefix(cap) = \(capDiffs)")
// cap behaviour at default limit
do { let cues = (0..<300).map { C($0 + 1, 0, 100) }   // 44850 pairs
    let old = OLD(cues: cues).issues; let s = SubtitleSchedule(cues: cues)
    print("300 all-overlap: old issues=\(old.count) new issues=\(s.issues.count) truncated=\(s.issuesTruncated) equal-to-old.prefix(10000)=\(s.issues == Array(old.prefix(10000)))") }
// Controller activeCue unchanged: compare with brute force on random lists
var acDiff = 0, acRuns = 0
for _ in 0..<500 { let n = 1 + rng.int(40); var cues: [SubtitleCue] = []
    for i in 0..<n { let s = Double(rng.int(100)) / 4; cues.append(C(i + 1, s, s + Double(rng.int(40)) / 4)) }
    let sch = SubtitleSchedule(cues: cues)
    for t in stride(from: -1.0, to: 40, by: 0.5) { acRuns += 1
        var best: SubtitleCue? = nil; for c in cues where c.contains(seconds: t) { if best == nil || c.startSeconds > best!.startSeconds { best = c } }
        if sch.activeCue(at: t) != best { acDiff += 1 } } }
print("activeCue vs brute force: runs=\(acRuns) differences=\(acDiff)")
print("in2-91 extras: lists=\(ex.imax) Int.max differences from old=\(ex.imaxDiff); negative limits (-3, Int.min) differences=\(ex.negDiff); Int.max-1 differences=\(ex.big1Diff); issueCount vs old.count differences=\(ex.cntDiff) of \(ex.cnt)")
exit(diffs + capDiffs + acDiff + ex.imaxDiff + ex.negDiff + ex.big1Diff + ex.cntDiff == 0 ? 0 : 1)
