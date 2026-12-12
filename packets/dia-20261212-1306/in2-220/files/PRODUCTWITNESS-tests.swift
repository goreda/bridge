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
let ds = ProductFileExpectation(path: "Sources/GorAVPlaybackCore/DisplaySize.swift", card: "in2-217")
let vp = ProductFileExpectation(path: "Sources/GorAVPlaybackCore/VideoParams.swift", card: "in2-207")

// S1 a present file is present, and the state carries the full path
check("S1", productFileState(ds, repoRoot: root, isReadable: readable([root + "/" + ds.path])) == .present(path: root + "/" + ds.path), "present state")

// S2 a missing file is missing, and the message names the FILE
let s2 = productFileState(ds, repoRoot: root, isReadable: readable([]))
if case .missing(let message) = s2 { check("S2", message.contains("DisplaySize.swift"), "message=\(message)") }
else { check("S2", false, "got \(s2)") }

// S3 and the message names the CARD that introduces it, so a red line has an owner
if case .missing(let message) = s2 { check("S3", message.contains("in2-217"), "message=\(message)") }
else { check("S3", false, "got \(s2)") }

// S4 the message says "not in product" rather than "test failed"
if case .missing(let message) = s2 { check("S4", message.hasPrefix("missing: ") && message.contains("not in product"), "message=\(message)") }
else { check("S4", false, "got \(s2)") }

// S5 no root is its own state, not a silent "missing"
check("S5", productFileState(ds, repoRoot: nil, isReadable: readable([])) == .noRoot, "noRoot")

// S6 an empty root is the same refusal
check("S6", productFileState(ds, repoRoot: "", isReadable: readable([])) == .noRoot, "empty root")

// S7 a list is measured in order, one state per expectation
let states = productFileStates([ds, vp], repoRoot: root, isReadable: readable([root + "/" + vp.path]))
check("S7", states.count == 2 && states[1] == .present(path: root + "/" + vp.path) && states[0] != states[1], "states=\(states)")

// S8 the all-present predicate is false when any is missing
check("S8", productFilesAllPresent([ds, vp], repoRoot: root, isReadable: readable([root + "/" + vp.path])) == false, "partial")

// S9 and true only when every one is present
check("S9", productFilesAllPresent([ds, vp], repoRoot: root, isReadable: readable([root + "/" + ds.path, root + "/" + vp.path])) == true, "all")

// S10 an empty expectation list is not "all present": nothing was measured
check("S10", productFilesAllPresent([], repoRoot: root, isReadable: readable([])) == false, "empty list")

// S11 a trailing slash on the root does not double the separator
check("S11", productFileState(ds, repoRoot: root + "/", isReadable: readable([root + "/" + ds.path])) == .present(path: root + "/" + ds.path), "trailing slash")

// S12 only a probed path is ever called present
var probed: [String] = []
let s12 = productFileState(ds, repoRoot: root, isReadable: { p in probed.append(p); return true })
check("S12", { if case .present(let p) = s12 { return probed == [p] }; return false }(), "probed=\(probed)")

// S13 the missing message uses the FILE NAME, not the whole path, so a log line stays readable
if case .missing(let message) = productFileState(ProductFileExpectation(path: "a/b/c/Thing.swift", card: "in2-999"), repoRoot: root, isReadable: readable([])) {
    check("S13", message.hasPrefix("missing: Thing.swift"), "message=\(message)")
} else { check("S13", false, "expected missing") }

// S14 the states are values: two identical measurements compare equal
check("S14", productFileState(ds, repoRoot: root, isReadable: readable([])) == productFileState(ds, repoRoot: root, isReadable: readable([])), "value equality")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
