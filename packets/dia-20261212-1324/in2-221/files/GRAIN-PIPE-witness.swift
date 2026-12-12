import Foundation

// in2-221 witness: the grain numbers that run are not traceable to the numbers he set.
// It changes nothing. It measures four things on the shipped tree and names each one.

var checks = 0
var failures = 0

func check(_ name: String, _ ok: Bool, _ detail: String) {
    checks += 1
    if !ok { failures += 1 }
    print("\(ok ? "ok  " : "FAIL") \(name): \(detail)")
}

func f(_ v: Double?) -> String { v.map { String(format: "%.4g", $0) } ?? "nil" }

// --- read the parameter registry (LookParameters.swift) so the two surfaces can be compared
let lpPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "LookParameters.swift"
let lpText = (try? String(contentsOfFile: lpPath, encoding: .utf8)) ?? ""
func registryDefault(_ name: String) -> Double? {
    for line in lpText.split(separator: "\n") where line.contains("LookParameter(name: \"\(name)\"") {
        guard let r = line.range(of: "defaultText: \"") else { return nil }
        let rest = line[r.upperBound...]
        guard let end = rest.firstIndex(of: "\"") else { return nil }
        return Double(rest[..<end])
    }
    return nil
}

var rt = PhotonGrainRuntime()
let published = rt.parameters

// 1. the size the runtime runs with, against the size the parameter registry publishes
let regSize = registryDefault("GRAIN_SIZE")
let runSize = published["GRAIN_SIZE"]
check("GRAIN_SIZE: one number, not two",
      regSize != nil && runSize != nil && abs(regSize! - runSize!) < 1e-9,
      "runtime \(f(runSize)) vs registry \(f(regSize))")

// 2. the same for strength
let regStrength = registryDefault("BASE_STRENGTH")
let runStrength = published["BASE_STRENGTH"]
check("BASE_STRENGTH: one number, not two",
      regStrength != nil && runStrength != nil && abs(regStrength! - runStrength!) < 1e-9,
      "runtime \(f(runStrength)) vs registry \(f(regStrength))")

// 3. a seek must not choose a strength. Whatever the strength was before the seek, it is after.
let before = rt.parameters["BASE_STRENGTH"]
rt.seek()
let after = rt.parameters["BASE_STRENGTH"]
check("seek() does not pick a strength",
      before != nil && after != nil && abs(before! - after!) < 1e-9,
      "before \(f(before)), after \(f(after))")

// 4. the mirror must say where the running size came from: a stored value and a default are
//    different facts, and today the mirror carries neither. Presence probe: it never calls the
//    symbol, so the target keeps compiling whether or not the field exists.
let mirrorFields = Set(Mirror(reflecting: rt.measurementMirror).children.compactMap { $0.label })
let originFields = mirrorFields.filter {
    let l = $0.lowercased()
    return l.contains("origin") || l.contains("stored") || (l.contains("user") && l.contains("size"))
}
check("the mirror says where GRAIN_SIZE came from",
      !originFields.isEmpty,
      originFields.isEmpty
        ? "missing: an origin field on MeasurementMirror (no way to tell a stored value from a default)"
        : "present: \(originFields.sorted().joined(separator: ", "))")

print(failures == 0 ? "ALL_CHECKS_PASS n=\(checks)" : "FAILURES \(failures)/\(checks)")
exit(failures == 0 ? 0 : 1)
