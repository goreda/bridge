import Foundation
import GorAVCore

// Acceptance for the converter card: a backend error that names its code reaches the
// caller as that code, instead of every thrown error becoming `.unsupported` at the seam.
// Base arm: this file does not compile against the base LabSwrConverter.swift, because
// LabSwrBackendRefusal does not exist there - red by construction.

var records: [(String, Bool, String)] = []
var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1 }
    records.append((name, ok, detail()))
}
func emit() {
    print("EVIDENCE n=\(records.count)")
    print("CLAIM existing-api=unchanged additions=LabSwrBackendRefusal")
    for (name, ok, detail) in records {
        print(ok ? "CHECK name=\(name) result=PASS" : "CHECK name=\(name) result=FAIL \(detail)")
    }
}

struct NamingRefusal: LabSwrBackendRefusal { let swrCode: LabSwrCode }
struct PlainRefusal: Error {}

final class StubBackend: LabSwrBackend {
    enum Behaviour { case succeed, refuseNaming, refusePlain, refuseNil, versionMismatch }
    let behaviour: Behaviour
    init(_ b: Behaviour) { behaviour = b }
    static var current: Behaviour = .succeed
    static func make(in inSpec: LabSwrSpec, out outSpec: LabSwrSpec) throws -> LabSwrBackend? {
        switch current {
        case .succeed: return StubBackend(.succeed)
        case .refuseNaming: throw NamingRefusal(swrCode: .nomem)
        case .refusePlain: throw PlainRefusal()
        case .refuseNil: return nil
        case .versionMismatch: return StubBackend(.versionMismatch)
        }
    }
    static func runtimeVersionMismatch() -> Bool { current == .versionMismatch }
    static func depVersions() -> String { "stub" }
    func reset() -> Int32 { 0 }
    func outSamples(_ n: Int32) -> Int32 { n }
    func delay(outRate: Int64) -> Int64 { 0 }
    func convert(out: [UnsafeMutablePointer<UInt8>?], cap: Int32,
                 inPlanes: [UnsafePointer<UInt8>?]?, n: Int32) -> Int32 { n }
}

let inSpec = LabSwrSpec(rate: 48000, fmt: .fltp, layout: .stereo)
let outSpec = LabSwrSpec(rate: 44100, fmt: .s16, layout: .stereo)

// 1. a naming refusal reaches the caller as its own code.
StubBackend.current = .refuseNaming
let named = LabSwrConverter.create(in: inSpec, out: outSpec, backend: StubBackend.self)
check("naming-refusal-keeps-its-code", named.0 == nil && named.1 == .nomem, "got \(named.1)")

// 2. an unnamed error still answers .unsupported, exactly as before.
StubBackend.current = .refusePlain
let plain = LabSwrConverter.create(in: inSpec, out: outSpec, backend: StubBackend.self)
check("plain-error-still-unsupported", plain.0 == nil && plain.1 == .unsupported, "got \(plain.1)")

// 3. a nil backend is still .nomem.
StubBackend.current = .refuseNil
let nilBackend = LabSwrConverter.create(in: inSpec, out: outSpec, backend: StubBackend.self)
check("nil-backend-is-nomem", nilBackend.0 == nil && nilBackend.1 == .nomem, "got \(nilBackend.1)")

// 4. the version gate still wins before the backend is asked.
StubBackend.current = .versionMismatch
let versioned = LabSwrConverter.create(in: inSpec, out: outSpec, backend: StubBackend.self)
check("version-gate-unchanged", versioned.0 == nil && versioned.1 == .version, "got \(versioned.1)")

// 5. argument validation is untouched.
StubBackend.current = .succeed
let arg = LabSwrConverter.create(in: nil, out: outSpec, backend: StubBackend.self)
check("argument-gate-unchanged", arg.0 == nil && arg.1 == .arg, "got \(arg.1)")

// 6. the ordinary path still builds a converter and answers .ok.
let ok = LabSwrConverter.create(in: inSpec, out: outSpec, backend: StubBackend.self)
check("good-backend-still-ok", ok.0 != nil && ok.1 == .ok, "got \(ok.1)")

emit()
if fail == 0 { print("ALL_CHECKS_PASS n=\(pass)") } else { print("CHECKS_FAILED pass=\(pass) fail=\(fail)") }
