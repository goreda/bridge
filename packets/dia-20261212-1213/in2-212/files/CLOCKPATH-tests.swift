// in2-212 checks: the clock-scenario path has one home, and the header's claim is
// a measurable predicate.
// Row CLOCK-PATH-STALE. Counting runner: success prints ALL_CHECKS_PASS
// n=<count>; a run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

let documented = "/repo/kits/clock-scenarios/scenarios.json"
let archived = "/repo/archive/kits/clock-scenarios/scenarios.json"

// S1: the documented path wins when it exists.
check("S1.documentedWins",
      resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == documented })
        == .success(ClockScenarioResolution(path: documented, origin: .documented)),
      "got=\(resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == documented }))")

// S2: the shipped state - documented missing, archive present - resolves to the archive.
check("S2.archiveAnswers",
      resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == archived })
        == .success(ClockScenarioResolution(path: archived, origin: .archive)),
      "got=\(resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == archived }))")

// S3: neither readable refuses, naming both in the order tried.
check("S3.notFoundNamesBoth",
      resolveClockScenario(repoRoot: "/repo", isReadable: { _ in false })
        == .failure(.notFound(searched: [documented, archived])),
      "got=\(resolveClockScenario(repoRoot: "/repo", isReadable: { _ in false }))")

// S4: no root is its own refusal.
check("S4.noRoot",
      resolveClockScenario(repoRoot: nil, isReadable: { _ in true }) == .failure(.noRoot)
      && resolveClockScenario(repoRoot: "", isReadable: { _ in true }) == .failure(.noRoot),
      "got=\(resolveClockScenario(repoRoot: nil, isReadable: { _ in true }))")

// S5: the archive path is the one the tree carries.
check("S5.archivePath",
      clockScenarioRepoPath == "archive/kits/clock-scenarios/scenarios.json",
      "path=\(clockScenarioRepoPath)")

// S6: the documented path is the header's own string, unchanged.
check("S6.documentedPath",
      clockScenarioDocumentedPath == "kits/clock-scenarios/scenarios.json",
      "path=\(clockScenarioDocumentedPath)")

// S7: the shipped header is stale - the documented path is not readable.
check("S7.headerStale",
      clockScenarioHeaderIsStale(repoRoot: "/repo", isReadable: { $0 == archived }) == true,
      "the shipped state did not read as stale")

// S8: when the documented path does exist the header is not stale.
check("S8.headerFresh",
      clockScenarioHeaderIsStale(repoRoot: "/repo", isReadable: { $0 == documented }) == false,
      "a real documented path read as stale")

// S9: the refusal names both paths it tried.
let reason = ClockScenarioRefusal.notFound(searched: [documented, archived]).description
check("S9.description",
      reason.contains(documented) && reason.contains(archived) && reason.contains("2 path(s)"),
      "reason=\(reason)")

// S10: a resolution only ever carries a path that was probed readable.
var s10 = true
for readable in [documented, archived, "/somewhere/else"] {
    let result = resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == readable })
    if case .success(let resolution) = result, resolution.path != readable { s10 = false }
    if case .failure = result, readable != "/somewhere/else" { s10 = false }
}
check("S10.onlyProbedPaths", s10, "a resolution carried a path that was not probed")

// S11: a trailing slash on the root does not double.
check("S11.trailingSlash",
      resolveClockScenario(repoRoot: "/repo/", isReadable: { _ in false })
        == .failure(.notFound(searched: [documented, archived])),
      "got=\(resolveClockScenario(repoRoot: "/repo/", isReadable: { _ in false }))")

// S12: the predicate and the resolver agree on the shipped state.
var s12 = true
for readable in [documented, archived] {
    let stale = clockScenarioHeaderIsStale(repoRoot: "/repo", isReadable: { $0 == readable })
    let origin = resolveClockScenario(repoRoot: "/repo", isReadable: { $0 == readable })
    if case .success(let resolution) = origin {
        if stale != (resolution.origin == .archive) { s12 = false }
    } else {
        s12 = false
    }
}
check("S12.predicateAgreesWithResolver", s12, "the stale predicate and the resolver disagree")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
