import Foundation
import GorAVPlaybackCore

// 1ns-199 standalone harness for NodeSourcePreparation (card 1ns-199, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/NodeSourcePreparation.swift. NOT_RUN: no toolchain
// on this machine. Grep of the d323efd5 tree: no test target references
// NodeSourcePreparation/PreparedLocalMedia/SourcePreparationError; the card's
// statement holds. Imports: Foundation + GorAVCore, both on Linux; the
// process path is Linux-only by design (#if os(Linux), :40-61) and the desk
// runs Linux. All URLs, filenames and script bodies are invented lab data;
// the fake resolver never touches the network.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsKind(_ label: String, _ want: String, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as SourcePreparationError {
        if case .kind(let k, _) = e { check(label, k == want) } else { check(label, false) }
    } catch { check(label, false) }
}

let transferURL = "https://transfer.it/t/LabToken123"
let megaURL = "https://mega.nz/file/LabKey#lab"
let plainURL = "https://lab.invalid/media.bin"
let root = NSTemporaryDirectory() + "lab-src-prep-\(UUID().uuidString)"
try! FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
func scriptFile(_ name: String, _ body: String) -> String {
    let p = root + "/" + name
    FileManager.default.createFile(atPath: p, contents: body.data(using: .utf8)!)
    return p
}
func prep(_ url: String, name: String? = nil, node: String = "/bin/sh",
          script: String = "/bin/true", timeout: Double = 25,
          cancellation: SourcePreparationCancellation = .init()) throws -> PreparedLocalMedia {
    try NodeSourcePreparation.prepare(url: url, selectedFilename: name, nodeExecutable: node,
                                      script: script, cacheRoot: root, timeout: timeout,
                                      cancellation: cancellation)
}

// route and selection refusals (:32-38)
throwsKind("N1-unsupported-route", "unsupported_route") { _ = try prep(plainURL) }
throwsKind("N2-selection-required", "selection_required") { _ = try prep(transferURL) }
throwsKind("N3-selection-empty", "selection_required") { _ = try prep(transferURL, name: "") }
throwsKind("N4-selection-slash", "selection_required") { _ = try prep(transferURL, name: "a/b") }
throwsKind("N5-selection-dotdot", "selection_required") { _ = try prep(transferURL, name: "..") }
throwsKind("N6-selection-control", "selection_required") { _ = try prep(transferURL, name: "a\u{01}b") }
// config refusals (:39)
throwsKind("N7-relative-node", "invalid_config") { _ = try prep(transferURL, name: "f.bin", node: "node") }
throwsKind("N8-relative-script", "invalid_config") { _ = try prep(transferURL, name: "f.bin", script: "s.js") }
throwsKind("N9-timeout-zero", "invalid_config") { _ = try prep(transferURL, name: "f.bin", timeout: 0) }
throwsKind("N10-timeout-over", "invalid_config") { _ = try prep(transferURL, name: "f.bin", timeout: 301) }
// cancellation (:50, :66)
let pre = SourcePreparationCancellation(); pre.cancel()
throwsKind("N11-cancelled-before-spawn", "cancelled") {
    _ = try prep(transferURL, name: "f.bin", cancellation: pre) }
// process refusals (:92, :51-54, :141, :143-145)
throwsKind("N12-spawn-failed", "spawn_failed") { _ = try prep(transferURL, name: "f.bin", node: "/nonexistent/lab-node") }
throwsKind("N13-bad-result", "bad_result") { _ = try prep(transferURL, name: "f.bin", node: "/bin/true") }
throwsKind("N14-source-refused", "source_refused") { _ = try prep(transferURL, name: "f.bin", node: "/bin/false") }
let sleeper = scriptFile("lab-sleep.sh", "sleep 5\n")
throwsKind("N15-timeout", "timeout") { _ = try prep(transferURL, name: "f.bin", script: sleeper, timeout: 0.2) }
let noisy = scriptFile("lab-noisy.sh", "while :; do echo lab; done\n")
throwsKind("N16-stdout-limit", "stdout_limit") { _ = try prep(transferURL, name: "f.bin", script: noisy, timeout: 10) }
// success path with an invented local resolver (:41-58); sh runs the script,
// so inside it $1 is the request path
let fake = scriptFile("lab-fake-node.sh", """
req="$1"
out=$(sed -n 's/.*"output":"\\([^"]*\\)".*/\\1/p' "$req" | sed 's/\\\\//g')
printf 'labdata' > "$out"
printf '{"fileURL":"file://%s","bytes":7,"integrity":"node-key-mac"}' "$out"
""")
let media = try! prep(transferURL, name: "f.bin", script: fake)
check("N17-prepared-fields", media.bytes == 7 && media.integrity == "node-key-mac" && media.path.hasSuffix("/media.bin"))
check("N18-prepared-file", FileManager.default.fileExists(atPath: media.path))
let dir = (media.path as NSString).deletingLastPathComponent
try! media.release()
check("N19-release-removes", !FileManager.default.fileExists(atPath: dir))
try! media.release()
check("N20-release-idempotent", true)
let media2 = try! prep(megaURL, script: fake)
check("N21-mega-no-selection", media2.bytes == 7)
try! media2.release()
// mega URL with a bad transfer-only name is still fine (selection unused for mega, :36)
let media3 = try! prep(megaURL, name: "a/b", script: fake)
check("N22-mega-ignores-selection", media3.bytes == 7)
try! media3.release()

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
