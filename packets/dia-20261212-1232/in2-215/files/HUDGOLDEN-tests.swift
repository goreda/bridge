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

let sha = "2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418"
let declaration = "photon-hud.lua SHA256 \(sha) (905 lines)"

// S1 the shipped declaration shape parses into its three facts
let s1 = parseHUDGoldenSource(declaration)
check("S1", (try? s1.get()) == HUDGoldenSource(fileName: "photon-hud.lua", sha256: sha, lineCount: 905), "got \(String(describing: try? s1.get()))")

// S2 the parsed sha is the declared one, not a truncation
check("S2", (try? s1.get())?.sha256.count == 64, "sha=\(String(describing: try? s1.get()))")

// S3 a declaration without the SHA256 marker is refused, not guessed
if case .failure(.notDeclared) = parseHUDGoldenSource("photon-hud.lua \(sha) (905 lines)") { check("S3", true) }
else { check("S3", false, "expected notDeclared") }

// S4 a short sha is a typed refusal
if case .failure(.badSHA256) = parseHUDGoldenSource("photon-hud.lua SHA256 2752d3b0 (905 lines)") { check("S4", true) }
else { check("S4", false, "expected badSHA256") }

// S5 a non-hex sha of the right length is still refused
let notHex = String(repeating: "z", count: 64)
if case .failure(.badSHA256) = parseHUDGoldenSource("photon-hud.lua SHA256 \(notHex) (905 lines)") { check("S5", true) }
else { check("S5", false, "expected badSHA256 for non-hex") }

// S6 a declaration that stops before the line count is a typed refusal, not a crash
if case .failure = parseHUDGoldenSource("photon-hud.lua SHA256 \(sha)") { check("S6", true) }
else { check("S6", false, "expected a refusal") }

// S7 zero lines is not a declaration of anything
if case .failure(.badLineCount) = parseHUDGoldenSource("photon-hud.lua SHA256 \(sha) (0 lines)") { check("S7", true) }
else { check("S7", false, "expected badLineCount for zero") }

// S8 a file name carrying a path separator is refused: the probe order owns the directories
if case .failure(.fileNameCarriesPath) = parseHUDGoldenSource("../photon-hud.lua SHA256 \(sha) (905 lines)") { check("S8", true) }
else { check("S8", false, "expected fileNameCarriesPath") }

// S9 the shipped tree does not carry the script: every probed path is named, in order
let root = "/repo"
let source = HUDGoldenSource(fileName: "photon-hud.lua", sha256: sha, lineCount: 905)
let s9 = hudGoldenSourcePath(source, repoRoot: root, isReadable: readable([]))
if case .failure(.notDeclared(let text)) = s9 {
    let dirs = hudGoldenSourceSearchDirectories()
    let expected = dirs.map { $0.isEmpty ? root + "/photon-hud.lua" : root + "/" + $0 + "/photon-hud.lua" }
    check("S9", expected.allSatisfy { text.contains($0) }, "text=\(text)")
} else { check("S9", false, "expected notDeclared, got \(s9)") }

// S10 the probe order is the declared order: the first readable directory wins
let hitInLua = hudGoldenSourcePath(source, repoRoot: root, isReadable: readable([root + "/lua/photon-hud.lua", root + "/kits/hud/photon-hud.lua"]))
check("S10", (try? hitInLua.get()) == root + "/lua/photon-hud.lua", "got \(String(describing: try? hitInLua.get()))")

// S11 only a probed path is ever returned
var probed: [String] = []
let s11 = hudGoldenSourcePath(source, repoRoot: root, isReadable: { p in probed.append(p); return p == root + "/kits/hud/photon-hud.lua" })
if case .success(let path) = s11 {
    check("S11", probed.contains(path) && probed.last == path, "probed=\(probed)")
} else { check("S11", false, "got \(s11)") }

// S12 no root is its own refusal
check("S12", hudGoldenSourcePath(source, repoRoot: nil, isReadable: readable([])) == .failure(.noRoot), "noRoot")

// S13 the harness constant is the tree's own path, and the shipped tree carries it
check("S13", hudGoldenHarnessDocumentedPath == "Sources/hud-state-tests/lua-harness.lua"
      && hudGoldenHarnessIsCarried(repoRoot: root, isReadable: readable([root + "/" + hudGoldenHarnessDocumentedPath])) == true, "harness")

// S14 the harness predicate is false when it is not there, so "carried" is not a constant
check("S14", hudGoldenHarnessIsCarried(repoRoot: root, isReadable: readable([])) == false, "harness false")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
