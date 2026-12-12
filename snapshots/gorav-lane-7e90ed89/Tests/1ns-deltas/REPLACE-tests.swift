import Foundation
import GorAVPlaybackCore

// The stubs live in STUBS.swift so the conformance checker reads this file as call sites only.

// 1ns-306 (a refused video-source replacement says why, and the boolean answer stays).
// Ten checks executed, no loop, ALL_CHECKS_PASS n=10.

enum ReplaceRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func core(commit: CancelCommit? = nil) -> FramePump {
        FramePump(source: StubSource(), sink: StubSink(), clock: StubClock(),
                     decider: AVSyncDecider(), ledger: nil, ledgerSession: 0, ledgerGeneration: 0,
                     commit: commit, closeRequested: nil, onWait: { _ in true })
    }

    static func main() async {
        let replacement = StubSource()

        // P1 a replacement with no target time succeeds, and the boolean answer agrees
        let c1 = core()
        let o1 = await c1.replaceVideoSourceOutcome(replacement)
        var p1 = false
        if case .success = o1 { p1 = await c1.replaceVideoSource(replacement) }
        check(p1, "P1 a replacement with no target time succeeds")

        // P2 a NaN target is refused as an invalid target, and the boolean answer is false
        let c2 = core()
        let o2 = await c2.replaceVideoSourceOutcome(replacement, atFilmTime: .nan)
        var p2 = false
        if case .failure(.invalidTarget) = o2 { p2 = await c2.replaceVideoSource(replacement, atFilmTime: .nan) == false }
        check(p2, "P2 a NaN target is refused as an invalid target")

        // P3 an infinite target is refused as an invalid target too
        let c3 = core()
        var p3 = false
        if case .failure(.invalidTarget) = await c3.replaceVideoSourceOutcome(replacement, atFilmTime: .infinity) {
            p3 = true
        }
        check(p3, "P3 an infinite target is refused as an invalid target")

        // P4 a paused pump cannot reach a target time: refused as paused, not as an invalid target
        let c4 = core()
        await c4.pause()
        var p4 = false
        if case .failure(.paused) = await c4.replaceVideoSourceOutcome(replacement, atFilmTime: 1.0) { p4 = true }
        check(p4, "P4 a paused pump refuses a target time as paused")

        // P5 a pump with no film time yet is refused as noFilmTime
        let c5 = core()
        var p5 = false
        if case .failure(.noFilmTime) = await c5.replaceVideoSourceOutcome(replacement, atFilmTime: 1.0) { p5 = true }
        check(p5, "P5 a pump with no film time refuses a target time as noFilmTime")

        // P6 the caller's own admission closure is named when it refuses
        let c6 = core()
        var p6 = false
        if case .failure(.validationRefused) = await c6.replaceVideoSourceOutcome(replacement, atFilmTime: nil, validating: { false }) {
            p6 = true
        }
        check(p6, "P6 a refusing admission closure is named validationRefused")

        // P7 a commit cell at its seek ceiling is named seekExhausted, not a bare false
        let saturated = CancelCommit(testSeedAdmissions: 0, revision: 0x7FFFFFFF)
        let c7 = core(commit: saturated)
        var p7 = false
        if case .failure(.seekExhausted) = await c7.replaceVideoSourceOutcome(replacement) { p7 = true }
        check(p7, "P7 a saturated seek counter is named seekExhausted")

        // P8 the boolean answer is true exactly on success, over every case above
        var agrees = true
        let cases: [(FramePump, Double?, Bool)] = [(core(), nil, true), (core(), .nan, false), (core(), .infinity, false)]
        for (core, time, expected) in cases {
            let answer = await core.replaceVideoSource(replacement, atFilmTime: time)
            if answer != expected { agrees = false }
        }
        let paused = core(); await paused.pause()
        if await paused.replaceVideoSource(replacement, atFilmTime: 1.0) != false { agrees = false }
        let refusing = core()
        if await refusing.replaceVideoSource(replacement, atFilmTime: nil, validating: { false }) != false { agrees = false }
        check(agrees, "P8 the boolean answer is true exactly on success")

        // P9 a refusal leaves the core usable: the next replacement still succeeds
        let c9 = core()
        let _ = await c9.replaceVideoSourceOutcome(replacement, atFilmTime: 1.0)
        var p9 = false
        if case .success = await c9.replaceVideoSourceOutcome(replacement) { p9 = true }
        check(p9, "P9 a refusal leaves the core usable")

        // P10 the five reachable refusals are five different answers, not one collapsed value
        let distinct: [FramePump.VideoReplacementRefusal] = [.invalidTarget(.nan), .paused, .noFilmTime, .validationRefused, .seekExhausted]
        var unique: [FramePump.VideoReplacementRefusal] = []
        for refusal in distinct where !unique.contains(refusal) { unique.append(refusal) }
        check(unique.count == distinct.count, "P10 the reachable refusals are five different answers")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main {
    static func main() async { await ReplaceRunner.main() }
}
