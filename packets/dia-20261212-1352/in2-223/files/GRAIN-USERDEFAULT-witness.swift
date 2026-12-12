import Foundation

// in2-223 witness: the Lua grain script carries a "user default" concept; the Swift twin does not.
// This card does not choose which number wins - it only shows that one side names a stored user value
// and the other side has nowhere to put one. Red on the base.

var checks = 0, failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String) {
    checks += 1; if !ok { failures += 1 }
    print("\(ok ? "ok  " : "FAIL") \(name): \(detail)")
}

let luaPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "photon-grain.lua"
let lua = (try? String(contentsOfFile: luaPath, encoding: .utf8)) ?? ""

// 1. the other side names the concept (this is the evidence, not the defect)
let luaSizeDefault = lua.contains("GRAIN_SIZE_BASE_USER_DEFAULT")
let luaStrengthDefault = lua.contains("GRAIN_STRENGTH_USER_DEFAULT")
check("the Lua script names a user default for size and strength",
      luaSizeDefault && luaStrengthDefault,
      "GRAIN_SIZE_BASE_USER_DEFAULT=\(luaSizeDefault) GRAIN_STRENGTH_USER_DEFAULT=\(luaStrengthDefault)")

// 2. the Swift twin's published parameters carry no such key
let rt = PhotonGrainRuntime()
let keys = Set(rt.parameters.keys)
let userKeys = keys.filter { $0.uppercased().contains("USER") || $0.uppercased().contains("DEFAULT") }
check("the Swift runtime publishes a user-default key",
      !userKeys.isEmpty,
      userKeys.isEmpty ? "missing: no USER/DEFAULT key among \(keys.count) published parameters" : "present: \(userKeys.sorted())")

// 3. and its measurement mirror has no field that says where a size or strength came from
let fields = Set(Mirror(reflecting: rt.measurementMirror).children.compactMap { $0.label })
let origin = fields.filter {
    let l = $0.lowercased()
    let namesTheValue = l.contains("size") || l.contains("strength")
    let namesTheSource = l.contains("origin") || l.contains("stored") || l.contains("user") || l.contains("default")
    return namesTheValue && namesTheSource
}
check("the mirror says whether size/strength came from the user or the factory",
      !origin.isEmpty,
      origin.isEmpty ? "missing: MeasurementMirror has \(fields.count) fields, none names the origin" : "present: \(origin.sorted())")

// 4. guard, so this card is not about numbers: today both sides ship the same defaults
func luaNumber(_ name: String) -> Double? {
    for line in lua.split(separator: "\n") where line.contains("local \(name)") {
        let parts = line.split(separator: "=")
        guard parts.count > 1 else { continue }
        let n = parts[1].split(separator: " ").first.map(String.init) ?? ""
        return Double(n)
    }
    return nil
}
let luaSize = luaNumber("GRAIN_SIZE"), luaStrength = luaNumber("GRAIN_BASE_STRENGTH")
let swiftSize = rt.parameters["GRAIN_SIZE"], swiftStrength = rt.parameters["BASE_STRENGTH"]
check("both sides ship the same default today (this is not the defect)",
      luaSize != nil && swiftSize != nil && abs(luaSize! - swiftSize!) < 1e-9 &&
      luaStrength != nil && swiftStrength != nil && abs(luaStrength! - swiftStrength!) < 1e-9,
      "size lua \(luaSize ?? -1) vs swift \(swiftSize ?? -1); strength lua \(luaStrength ?? -1) vs swift \(swiftStrength ?? -1)")

print(failures == 0 ? "ALL_CHECKS_PASS n=\(checks)" : "FAILURES \(failures)/\(checks)")
exit(failures == 0 ? 0 : 1)
