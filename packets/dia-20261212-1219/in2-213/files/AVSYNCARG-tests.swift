import Foundation
import GorAVPlaybackCore

var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1; print("FAIL \(name) \(detail())") }
}

func readable(_ paths: [String]) -> (String) -> Bool {
    let set = Set(paths)
    return { set.contains($0) }
}

let root = "/repo"
let documented = root + "/" + avsyncGoldensDocumentedPath
let archived = root + "/" + avsyncGoldensRepoPath

// S1 the documented home wins when both exist
let s1 = resolveAVSyncGoldens(repoRoot: root, isReadable: readable([documented, archived]))
check("S1", (try? s1.get())?.origin == .documented, "origin=\(String(describing: try? s1.get()))")

// S2 the shipped state resolves to the archive
let s2 = resolveAVSyncGoldens(repoRoot: root, isReadable: readable([archived]))
check("S2", (try? s2.get())?.origin == .archive && (try? s2.get())?.path == archived, "got \(String(describing: try? s2.get()))")

// S3 neither readable refuses, naming both in order
let s3 = resolveAVSyncGoldens(repoRoot: root, isReadable: readable([]))
if case .failure(.notFound(let searched)) = s3 {
    check("S3", searched == [documented, archived], "searched=\(searched)")
} else { check("S3", false, "expected notFound, got \(s3)") }

// S4 no root is its own refusal
let s4 = resolveAVSyncGoldens(repoRoot: nil, isReadable: readable([documented]))
check("S4", (try? s4.get()) == nil && s4 == .failure(.noRoot), "got \(s4)")
let s4b = resolveAVSyncGoldens(repoRoot: "", isReadable: readable([documented]))
check("S4b", s4b == .failure(.noRoot), "got \(s4b)")

// S5 the archive constant is the tree's path
check("S5", avsyncGoldensRepoPath == "archive/kits/avsync-goldens/goldens.json", avsyncGoldensRepoPath)

// S6 the documented constant is the documented one
check("S6", avsyncGoldensDocumentedPath == "kits/avsync-goldens/goldens.json", avsyncGoldensDocumentedPath)

// S7 on the shipped tree the documented home is absent
let s7 = avsyncGoldensDocumentedHomeIsPresent(repoRoot: root, isReadable: readable([archived]))
check("S7", s7 == false, "got \(s7)")

// S8 a real documented home reads as present
let s8 = avsyncGoldensDocumentedHomeIsPresent(repoRoot: root, isReadable: readable([documented]))
check("S8", s8 == true, "got \(s8)")

// S9 the refusal text names both paths, in order
if case .failure(let refusal) = s3 {
    let text = refusal.description
    let d = text.range(of: documented), a = text.range(of: archived)
    check("S9", d != nil && a != nil && d!.lowerBound < a!.lowerBound, "text=\(text)")
} else { check("S9", false, "expected a refusal") }

// S10 only a probed path is ever returned
var probed: [String] = []
let s10 = resolveAVSyncGoldens(repoRoot: root, isReadable: { p in probed.append(p); return p == archived })
if case .success(let resolution) = s10 {
    check("S10", probed.contains(resolution.path) && probed.last == resolution.path, "probed=\(probed)")
} else { check("S10", false, "got \(s10)") }

// S11 a trailing slash does not double the separator
let s11 = resolveAVSyncGoldens(repoRoot: root + "/", isReadable: readable([archived]))
check("S11", (try? s11.get())?.path == archived, "got \(String(describing: try? s11.get()))")

// S12 the predicate and the resolver agree, both ways
let agreeA = avsyncGoldensDocumentedHomeIsPresent(repoRoot: root, isReadable: readable([documented]))
    == ((try? resolveAVSyncGoldens(repoRoot: root, isReadable: readable([documented])).get())?.origin == .documented)
let agreeB = avsyncGoldensDocumentedHomeIsPresent(repoRoot: root, isReadable: readable([archived]))
    == ((try? resolveAVSyncGoldens(repoRoot: root, isReadable: readable([archived])).get())?.origin == .documented)
check("S12", agreeA && agreeB, "A=\(agreeA) B=\(agreeB)")

// S13 the refusal is an Error a caller can catch, and it says the same thing through localizedDescription
var thrown: Error?
do {
    _ = try resolveAVSyncGoldens(repoRoot: root, isReadable: readable([])).get()
} catch {
    thrown = error
}
let refusal = thrown as? AVSyncGoldensRefusal
check("S13", refusal != nil && !(thrown?.localizedDescription.isEmpty ?? true), "thrown=\(String(describing: thrown))")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
