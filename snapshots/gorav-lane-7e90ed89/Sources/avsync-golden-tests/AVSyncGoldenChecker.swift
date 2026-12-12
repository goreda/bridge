import Foundation
import GorAVPlaybackCore

/// An unreadable field is not NaN: NaN compares unequal and reads as a product FAIL. An unreadable field
/// is an instrument error and carries no verdict.
func bitsDouble(_ v: Any?) -> Double? {
    guard let hex = v as? String, let bits = UInt64(hex, radix: 16) else { return nil }
    return Double(bitPattern: bits)
}

/// Named tolerance constant: the goldens sit at +/-AVSYNC_TOLERANCE_MS around each half-frame threshold.
let AVSYNC_TOLERANCE_MS: Double = 1

func avsyncDecisionString(_ d: FrameDecision) -> String {
    switch d { case .show: return "show"; case .drop: return "drop"; case .wait(let w): return "wait(\(w))" }
}
func avsyncExpectString(_ e: [String: Any]) -> String? {
    switch e["decision"] as? String ?? "" {
    case "wait":
        guard let w = bitsDouble(e["waitBits"]) else { return nil }
        return "wait(\(w))"
    case let s: return s
    }
}

/// flipMs: negative control. Shifts every `now` by flipMs; a shift of +/-AVSYNC_TOLERANCE_MS must flip boundary rows.
func runAVSyncGoldens(path: String, flipMs: Double) -> (pass: Int, fail: Int, instrument: Int) {
    var pass = 0, fail = 0, instrument = 0
    guard let data = FileManager.default.contents(atPath: path),
          let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let maxWait = (root["maxWaitSeconds"] as? NSNumber)?.doubleValue,
          let tol = (root["toleranceMs"] as? NSNumber)?.doubleValue else { print("FAIL cannot load \(path)"); return (0, 1, 0) }
    if tol != AVSYNC_TOLERANCE_MS { print("FAIL toleranceMs \(tol) != AVSYNC_TOLERANCE_MS"); fail += 1 }
    let decider = AVSyncDecider(maxWaitSeconds: maxWait)
    func check(_ label: String, _ t: [String: Any]) {
        guard let pts = bitsDouble(t["ptsBits"]), let nowBits = bitsDouble(t["nowBits"]),
              let fd = bitsDouble(t["fdBits"]) else {
            instrument += 1
            print("INSTRUMENT-ERROR \(label) field=bits input=ptsBits=\(String(describing: t["ptsBits"])) nowBits=\(String(describing: t["nowBits"])) fdBits=\(String(describing: t["fdBits"]))")
            return
        }
        let now = nowBits + flipMs / 1000.0
        let got = avsyncDecisionString(decider.decide(ptsSeconds: pts, nowSeconds: now, frameDuration: fd))
        guard let want = avsyncExpectString(t["expect"] as! [String: Any]) else {
            instrument += 1
            print("INSTRUMENT-ERROR \(label) field=expect.waitBits input=\(String(describing: (t["expect"] as? [String: Any])?["waitBits"]))")
            return
        }
        if got == want { pass += 1 } else { fail += 1; print("FAIL \(label): pts=\(pts) now=\(now) fd=\(fd) want=\(want) got=\(got)") }
    }
    for (i, t) in (root["thresholdRows"] as? [[String: Any]] ?? []).enumerated() { check("threshold[\(i)] \(t["group"] ?? "") \(t["offsetMs"] ?? "")ms", t) }
    for key in ["straddlingSequences", "dropBurstRecovery"] {
        for s in root[key] as? [[String: Any]] ?? [] {
            for (i, t) in (s["ticks"] as? [[String: Any]] ?? []).enumerated() { check("\(s["name"] ?? "?")[\(i)] \(t["note"] ?? "")", t) }
        }
    }
    return (pass, fail, instrument)
}

// Entry point (lane a: the target shipped without one - this file defined
// runAVSyncGoldens but nothing ever called it). Usage:
//   avsync-golden-tests <goldens.json>
// Contract: flip=0 must be all-pass; shifting every `now` by +/- the named
// tolerance (1ms) is the negative control and must flip at least one
// boundary row each way.
guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: avsync-golden-tests <goldens.json>\n".data(using: .utf8)!)
    exit(2)
}
let avsyncGoldensPath = CommandLine.arguments[1]
let avsyncBase = runAVSyncGoldens(path: avsyncGoldensPath, flipMs: 0)
let avsyncPlus = runAVSyncGoldens(path: avsyncGoldensPath, flipMs: AVSYNC_TOLERANCE_MS)
let avsyncMinus = runAVSyncGoldens(path: avsyncGoldensPath, flipMs: -AVSYNC_TOLERANCE_MS)
let instrumentTotal = avsyncBase.instrument + avsyncPlus.instrument + avsyncMinus.instrument
let avsyncVerdict = (avsyncBase.fail == 0 && avsyncPlus.fail > 0 && avsyncMinus.fail > 0) ? "green" : "red"
// The summary names the class it measured: a run is "green, N instrument errors", never plain green with N > 0.
print("avsync-golden-tests: \(avsyncVerdict), \(instrumentTotal) instrument errors; base \(avsyncBase.pass) PASS \(avsyncBase.fail) FAIL; +1ms flips \(avsyncPlus.fail); -1ms flips \(avsyncMinus.fail)")
// An instrument error is not a pass and not a fail, and it breaks the green: "green, N instrument errors".
guard avsyncBase.fail == 0, avsyncBase.pass > 0, avsyncPlus.fail > 0, avsyncMinus.fail > 0 else { exit(1) }
guard instrumentTotal == 0 else { exit(3) }
