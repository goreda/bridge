// Linux harness: generate the three in-use states, byte-compare with the
// fixtures the Lua itself produced, and verify the fixture sha256 manifest.
import Foundation
var failed = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS \(name)") } else { failed += 1; print("FAIL \(name)") }
}
let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let manifest: [(String, String)] = [
    ("extended", "0fb97b85fe444e295f5c04cd0a79882376d0fa7fe3921d2ca94c39f2119f0fee"),
    ("legacy",   "3abad1559275126ef2bd0ef6b9e9386d1446a94ccc0579c93e9636d539797367"),
    ("pack",     "b93be90f1b0b19c3c1efa529e560f554b6439d6fb3a367ecc427a7c0f78b8014"),
]
// sha256 self-test (FIPS known vector).
check(SHA256.hash(Array("abc".utf8)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "sha256 self-test")
for (name, sha) in manifest {
    let url = URL(fileURLWithPath: dir + "/" + name + ".glsl")
    guard let data = try? Data(contentsOf: url) else { check(false, "\(name) fixture readable"); continue }
    let fixture = String(decoding: data, as: UTF8.self)
    check(SHA256.hash(Array(data)) == sha, "\(name) fixture sha256 locked")
    let generated: String
    switch name {
    case "extended": generated = VRLookShaderTwin.extended()
    case "legacy":   generated = VRLookShaderTwin.legacy()
    default:         generated = VRLookShaderTwin.pack()
    }
    check(generated == fixture, "\(name) byte-for-byte equal (\(generated.utf8.count) vs \(data.count) bytes)")
    check(SHA256.hash(Array(generated.utf8)) == sha, "\(name) generated sha256 matches manifest")
}
// d3_budget: default-off passes any variant unchanged.
let ext = VRLookShaderTwin.extended()
check(VRLookShaderTwin.d3BudgetSource(ext, on: false, flatMono: true, sourceLayout: 0) == ext, "d3 budget off = unchanged")
check(VRLookShaderTwin.d3BudgetSource(ext, on: true, flatMono: false, sourceLayout: 0) == ext, "d3 budget not flat-mono = unchanged")
// in2-2 part 2: MSL twin emission (NOT_RUN for Metal compile; owner checks).
let mslDir = dir + "/msl"
try? FileManager.default.createDirectory(atPath: mslDir, withIntermediateDirectories: true)
for (name, glsl) in [("extended", VRLookShaderTwin.extended()), ("legacy", VRLookShaderTwin.legacy()), ("pack", VRLookShaderTwin.pack())] {
    let msl = VRMSLGenerator.emit(variant: name, glsl: glsl)
    try! msl.write(toFile: mslDir + "/vr_look_" + name + ".metal", atomically: true, encoding: .utf8)
    check(msl.contains("fragment float4 vr_look_"), "\(name) msl has fragment entry")
    let code = msl.components(separatedBy: "\n").map { line -> String in
        if let r = line.range(of: "//") { return String(line[line.startIndex..<r.lowerBound]) }
        return line
    }.joined(separator: "\n")
    check(!code.contains("HOOKED") && !code.contains("D3_TITLE_tex"), "\(name) msl plumbing translated")
    check(!msl.contains("//!"), "\(name) msl directives stripped")
    check(msl.contains("NOT WIRED (v2)") && msl.contains("target = vr.size; // NOT WIRED") || msl.contains("vr.target = vr.size; // NOT WIRED"), "\(name) msl fragment entries marked NOT WIRED")
    check(!code.contains("vec2") && !code.contains("vec3") && !code.contains("vec4") && !code.contains("mat2") && !code.contains("dFdx") && !code.contains("dFdy"),
          "\(name) msl type/derivative tokens translated")
    print("msl \(name): \(msl.utf8.count) bytes")
}
print(failed == 0 ? "ALL PASS" : "FAILURES=\(failed)")

exit(Int32(failed))
