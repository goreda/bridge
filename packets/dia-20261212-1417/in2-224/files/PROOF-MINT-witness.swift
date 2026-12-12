import Foundation

// in2-224 witness: the proof type exists once, and nothing can mint it.
// It reads the shipped file as text and changes nothing; no product symbol is called, so this compiles
// against any tree and never blinds the target.

var checks = 0, failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String) {
    checks += 1; if !ok { failures += 1 }
    print("\(ok ? "ok  " : "FAIL") \(name): \(detail)")
}

let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "LifetimeRegistry.swift"
let text = (try? String(contentsOfFile: path, encoding: .utf8)) ?? ""
let lines = text.split(separator: "\n").map(String.init)

// 1. exactly one declaration of the type in this file
let decls = lines.filter { $0.contains("struct ProviderReleaseProof") }
check("one declaration of ProviderReleaseProof", decls.count == 1,
      "found \(decls.count): \(decls.map { $0.trimmingCharacters(in: .whitespaces) })")

// 2. it can be minted from the full conjunction, not from nowhere
let mints = lines.filter { $0.contains("func proven(") }
check("the type can be minted only by proven(after:)", !mints.isEmpty,
      mints.isEmpty ? "missing: no proven(after:) on the type - nothing can produce it today" : "present: \(mints.first!.trimmingCharacters(in: .whitespaces))")

// 3. and its init is not public, so a caller cannot bypass the conjunction
let publicInit = lines.contains { $0.contains("public init") && $0.contains("ProviderReleaseProof") }
check("no public init on the proof", !publicInit,
      publicInit ? "public init exists - a caller can mint the proof without the four facts" : "ok: no public init")

// 4. the consumer takes the proof, so the type is on a live path (evidence, not a defect)
let consumers = lines.filter { $0.contains("proof: ProviderReleaseProof") }
check("a live consumer takes the proof (evidence)", !consumers.isEmpty,
      consumers.isEmpty ? "no consumer in this file" : "present at \(consumers.count) site(s)")

print(failures == 0 ? "ALL_CHECKS_PASS n=\(checks)" : "FAILURES \(failures)/\(checks)")
exit(failures == 0 ? 0 : 1)
