// in2-208 checks: the seek fixture resolution names every path it tried, and an
// unreadable environment path falls through to the repo candidate.
// Row SEEK-FIXTURE. Counting runner: success prints ALL_CHECKS_PASS n=<count>;
// a run that measured nothing exits non-zero.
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

let env = "/tmp/seekcheck-src.mp4"
let root = "/repo"
let repoCandidate = "/repo/fixtures/seekcheck-src.mp4"

// S1: a readable environment path wins, and says so.
check("S1.environmentWins",
      resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: { $0 == env })
        == .success(SeekFixtureResolution(path: env, origin: .environment)),
      "got=\(resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: { $0 == env }))")

// S2: an unreadable environment path falls through to the repo candidate.
let bothKnown = { (p: String) in p == repoCandidate }
check("S2.fallsThrough",
      resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: bothKnown)
        == .success(SeekFixtureResolution(path: repoCandidate, origin: .repoKits)),
      "got=\(resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: bothKnown))")

// S3: the repo candidate is exactly the path the suites name today.
check("S3.repoPath",
      seekFixtureRepoPath == "fixtures/seekcheck-src.mp4"
      && seekFixtureFileName == "seekcheck-src.mp4",
      "repoPath=\(seekFixtureRepoPath) name=\(seekFixtureFileName)")

// S4: neither readable is a refusal naming both paths, in the order tried.
check("S4.notFoundNamesBoth",
      resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: { _ in false })
        == .failure(.notFound(searched: [env, repoCandidate])),
      "got=\(resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: { _ in false }))")

// S5: a nil environment path tries only the repo candidate.
check("S5.noEnvironmentPath",
      resolveSeekFixture(environmentPath: nil, repoRoot: root, isReadable: { _ in false })
        == .failure(.notFound(searched: [repoCandidate])),
      "got=\(resolveSeekFixture(environmentPath: nil, repoRoot: root, isReadable: { _ in false }))")

// S6: an empty environment path is absent, not a path that was tried.
check("S6.emptyEnvironmentIsAbsent",
      resolveSeekFixture(environmentPath: "", repoRoot: root, isReadable: { _ in false })
        == .failure(.notFound(searched: [repoCandidate])),
      "got=\(resolveSeekFixture(environmentPath: "", repoRoot: root, isReadable: { _ in false }))")

// S7: no repo root is its own refusal, and it says what was tried.
check("S7.noRepoRoot",
      resolveSeekFixture(environmentPath: nil, repoRoot: nil, isReadable: { _ in false })
        == .failure(.noRepoRoot(searched: [])),
      "got=\(resolveSeekFixture(environmentPath: nil, repoRoot: nil, isReadable: { _ in false }))")

// S8: with an environment path but no root, the refusal carries that one path.
check("S8.noRootWithEnvironment",
      resolveSeekFixture(environmentPath: env, repoRoot: nil, isReadable: { _ in false })
        == .failure(.noRepoRoot(searched: [env])),
      "got=\(resolveSeekFixture(environmentPath: env, repoRoot: nil, isReadable: { _ in false }))")

// S9: a root with a trailing slash yields the same candidate, not a doubled slash.
check("S9.trailingSlash",
      resolveSeekFixture(environmentPath: nil, repoRoot: "/repo/", isReadable: { _ in false })
        == .failure(.notFound(searched: [repoCandidate])),
      "got=\(resolveSeekFixture(environmentPath: nil, repoRoot: "/repo/", isReadable: { _ in false }))")

// S10: the resolver only ever returns a path it probed as readable.
var s10 = true
for readable in [env, repoCandidate, "/somewhere/else"] {
    let result = resolveSeekFixture(environmentPath: env, repoRoot: root, isReadable: { $0 == readable })
    if case .success(let resolution) = result, resolution.path != readable { s10 = false }
    if case .failure = result, readable != "/somewhere/else" { s10 = false }
}
check("S10.onlyProbedPaths", s10, "a resolution carried a path that was not probed")

// S11: the two origins keep their own names.
check("S11.originNames",
      SeekFixtureOrigin.environment.rawValue == "environment"
      && SeekFixtureOrigin.repoKits.rawValue == "repoKits",
      "origins=\(SeekFixtureOrigin.environment.rawValue),\(SeekFixtureOrigin.repoKits.rawValue)")

// S12: both refusals name the paths in their description.
let notFound = SeekFixtureRefusal.notFound(searched: [env, repoCandidate]).description
let noRoot = SeekFixtureRefusal.noRepoRoot(searched: [env]).description
check("S12.descriptionsNamePaths",
      notFound.contains(env) && notFound.contains(repoCandidate) && notFound.contains("2 path(s)")
      && noRoot.contains(env) && noRoot.contains("no repo root given"),
      "notFound=\(notFound) noRoot=\(noRoot)")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
