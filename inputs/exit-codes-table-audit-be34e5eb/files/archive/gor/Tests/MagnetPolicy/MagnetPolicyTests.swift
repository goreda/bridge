// MagnetPolicyTests: what a magnet search shows, against the owner's ruling.
//
// Owner 2026-12-11 02:45: "uindex bazen sonuç göstermiyor bazı aramalarda magnet panelde.
// aramalar uindex sonucu öncelikli olmalı. hiçbir aramada seeder 0 olanlar gözükmesin çok
// anlamsız."
//
// The policy block is extracted from Sources/gor/Media/Torrent.swift by extract-policy.py, so
// this runs against the shipped decision. The panel and WebKit call sites cannot run on Linux;
// run.py pins them by reading the source.
import Foundation
#if canImport(Glibc) || canImport(Darwin)
struct Row {
    let source: String
    let seeds: Int?
    let claims: [String: Int]
}

func runAll() -> Int {
    var failures = 0
    func check(_ ok: Bool, _ label: String) {
        if !ok { print("FAIL " + label); failures += 1 }
    }
    func best(_ r: Row) -> Int? { MagnetPolicy.bestKnownSeeds(claims: r.claims, seeds: r.seeds) }

    // T1: a known zero is hidden, an unknown count is not a zero.
    check(MagnetPolicy.keepsSeeds(0) == false, "T1 a known zero is hidden")
    check(MagnetPolicy.keepsSeeds(nil) == true, "T1 an unknown count is kept")
    check(MagnetPolicy.keepsSeeds(1) == true, "T1 one seeder is kept")

    // T2: the best claim any source reported beats the row's own field.
    check(MagnetPolicy.bestKnownSeeds(claims: ["a": 0, "b": 7], seeds: 0) == 7, "T2 the highest claim wins")
    check(MagnetPolicy.bestKnownSeeds(claims: [:], seeds: 3) == 3, "T2 the row's own count when there is no claim")
    check(MagnetPolicy.bestKnownSeeds(claims: [:], seeds: nil) == nil, "T2 unknown stays unknown")

    // T3: the filter runs after the merge, so a second source's positive claim saves a row.
    let rows = [Row(source: "uindex", seeds: 0, claims: ["uindex": 0]),
                Row(source: "apibay", seeds: nil, claims: [:]),
                Row(source: "knaben", seeds: 5, claims: [:]),
                Row(source: "bt4g", seeds: 0, claims: ["bt4g": 0, "apibay": 2])]
    let kept = MagnetPolicy.seedFiltered(rows) { best($0) }
    check(kept.count == 3, "T3 three of four kept, got \(kept.count)")
    check(!kept.map(\.source).contains("uindex"), "T3 the known zero is dropped")
    check(kept.map(\.source) == ["apibay", "knaben", "bt4g"],
          "T3 unknown, positive, and the row a second source rescued, got \(kept.map(\.source))")

    // T4: over budget, the cut keeps the late low-seed provider the priority order ranks first.
    var many: [Row] = (0..<6).map { Row(source: "apibay", seeds: 100 - $0, claims: [:]) }
    many.append(Row(source: "uindex", seeds: 1, claims: [:]))
    many.append(Row(source: "uindex", seeds: 2, claims: [:]))
    let cut = MagnetPolicy.windowed(many, limit: 3,
                                    rank: { $0.source == "uindex" ? 0 : 2 },
                                    seeds: { Int64($0.seeds ?? -1) })
    check(cut.count == 3, "T4 the window is the limit, got \(cut.count)")
    check(cut.filter { $0.source == "uindex" }.count == 2, "T4 both uindex rows survive the cut")
    check(cut.contains { $0.source == "apibay" && $0.seeds == 100 }, "T4 the highest seed row still fills the window")

    // T5: under the limit nothing is cut and the input order stands.
    let small = MagnetPolicy.windowed(many, limit: 100,
                                      rank: { $0.source == "uindex" ? 0 : 2 },
                                      seeds: { Int64($0.seeds ?? -1) })
    check(small.map(\.source) == many.map(\.source), "T5 under the limit the input order stands")

    // T6: a typed search opens on the priority order.
    check(MagnetPolicy.searchSortKey == "priority", "T6 search sort key is priority, got \(MagnetPolicy.searchSortKey)")
    check(MagnetPolicy.searchSortDescending == true, "T6 priority opens descending")

    // T7: uindex leads the list and keeps the order it arrived in; every other source follows in
    // arrival order too. Owner 2026-12-14 02:45: "uindex sonuçları listede önce gelsin".
    let mixed = [Row(source: "apibay", seeds: 90, claims: [:]),
                 Row(source: "uindex", seeds: 1, claims: [:]),
                 Row(source: "knaben", seeds: 50, claims: [:]),
                 Row(source: "uindex", seeds: 9, claims: [:]),
                 Row(source: "bt4g", seeds: 7, claims: [:])]
    let ordered = MagnetPolicy.priorityOrdered(mixed, rank: { $0.source == "uindex" ? 0 : 1 })
    check(ordered.map(\.source) == ["uindex", "uindex", "apibay", "knaben", "bt4g"],
          "T7 uindex first, arrival order kept, got \(ordered.map(\.source))")
    check(ordered.filter { $0.source == "uindex" }.map { $0.seeds } == [1, 9],
          "T7 uindex rows keep their own order, not seeds order")
    check(ordered.count == mixed.count, "T7 the partition loses no row")

    // T8: the empty-uindex line names counts and a reason code, and never the query.
    let noHit = MagnetPolicy.uindexDiagnosis(parsed: 0, merged: 0, kept: 0, unavailable: nil)
    check(noHit == "magnet uindex: parsed=0 merged=0 kept=0 reason=no_hit", "T8 no_hit line, got \(noHit)")
    let filtered = MagnetPolicy.uindexDiagnosis(parsed: 4, merged: 4, kept: 0, unavailable: nil)
    check(filtered == "magnet uindex: parsed=4 merged=4 kept=0 reason=filtered_all", "T8 filtered_all line, got \(filtered)")
    let adapter = MagnetPolicy.uindexDiagnosis(parsed: 0, merged: 0, kept: 0, unavailable: "walled")
    check(adapter == "magnet uindex: parsed=0 merged=0 kept=0 reason=adapter_error", "T8 adapter_error line, got \(adapter)")
    check(!noHit.contains("=") || !noHit.lowercased().contains("query"), "T8 the line carries no query text")

    if failures > 0 { print("FAIL MagnetPolicy checks failures=\(failures)"); return 1 }
    print("PASS MagnetPolicy checks")
    return 0
}

@main
struct MagnetPolicyTests {
    static func main() {
        if runAll() != 0 { exit(1) }
    }
}
#endif
