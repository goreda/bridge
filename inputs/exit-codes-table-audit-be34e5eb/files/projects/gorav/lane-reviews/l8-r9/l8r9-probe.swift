import Foundation
import GorAVSubtitles

var failures: [String] = []
func check(_ cond: Bool, _ name: String) { print("\(cond ? "PASS" : "FAIL") \(name)"); if !cond { failures.append(name) } }

final class CountingRenderer: SubtitleRendering, @unchecked Sendable {
    var calls = 0; var prestamp: UInt64? = nil
    func renderOverlay(plan: SubtitleOverlayPlan, ass: ASSDocument?, frameWidth: Int, frameHeight: Int) -> RenderResult {
        calls += 1
        let bytes = OverlayBudget.checkedBytes(width: frameWidth, height: frameHeight) ?? 0
        return RenderResult(rgba: [UInt8](repeating: 0, count: bytes), diagnostics: [],
                            orientationRowsTopDown: true, sourcePlanDigest: prestamp)
    }
}

func cues(_ n: Int) -> [SubtitleCue] {
    (0..<n).map { SubtitleCue(index: $0, startMs: 0, endMs: 1000, lines: ["x"]) }
}

let ses = SubtitleSession(sessionID: 1, generation: 0)

// 1. over-count plan (65 cues > maxPlanCues 64)
let over = SubtitleOverlayPlan(session: ses, ptsMs: 0, cues: cues(65), frameWidth: 64, frameHeight: 36)
check(over.digestTruncated && over.contentDigest == 0, "P1 65-cue plan truncated, digest pinned 0")
let f1 = OverlayFencer()
check(f1.beginPaint(over) == nil, "P1 fencer refuses truncated plan")

// 2. two DIFFERENT over-budget plans share no identity (both refused typed)
let over2 = SubtitleOverlayPlan(session: ses, ptsMs: 0, cues: cues(100), frameWidth: 64, frameHeight: 36)
check(over2.digestTruncated && f1.beginPaint(over2) == nil, "P2 second over-budget plan also refused (no shared identity)")

// 3. hash-bytes truncation: one cue with a 5MiB line
let big = String(repeating: "a", count: 5_000_000)
let bigPlan = SubtitleOverlayPlan(session: ses, ptsMs: 0, cues: [SubtitleCue(index: 0, startMs: 0, endMs: 1, lines: [big])], frameWidth: 64, frameHeight: 36)
check(bigPlan.digestTruncated && bigPlan.contentDigest == 0, "P3 5MiB line plan truncated typed")

// 4. validated() throws on truncated
do { _ = try SubtitleOverlayPlan.validated(session: ses, ptsMs: 0, cues: cues(65), frameWidth: 64, frameHeight: 36); check(false, "P4 validated throws truncated") }
catch SubtitleOverlayPlan.PlanValidationError.budgetExceeded { check(true, "P4 validated throws truncated") }
catch { check(false, "P4 validated throws truncated") }

// 5. L2Seam.payload refuses truncated plan typed
do {
    _ = try L2Seam.payload(plan: over, rendered: RenderResult(rgba: [], diagnostics: [], orientationRowsTopDown: true),
                           frameSessionID: "s", frameSessionGeneration: 0, frameSequence: 0,
                           frameSurfaceRevision: 0, framePtsSeconds: 0, frameWidth: 64, frameHeight: 36)
    check(false, "P5 seam refuses truncated typed")
} catch L2SeamError.truncatedPlan { check(true, "P5 seam refuses truncated typed") } catch { check(false, "P5 seam refuses truncated typed") }

// 6. beginRender atomic admission: stale lease triggers NO render work
let f6 = OverlayFencer(); let rend6 = CountingRenderer()
let pipe6 = OverlayPipeline(fencer: f6, renderer: rend6)
let good = SubtitleOverlayPlan(session: f6.currentIdentity, ptsMs: 0, cues: cues(1), frameWidth: 64, frameHeight: 36)
guard let lease6 = pipe6.begin(plan: good) else { check(false, "P6 lease"); exit(1) }
_ = f6.invalidate(reason: .seek)
let r6 = pipe6.renderAndSeal(lease: lease6, plan: good, ass: nil, frameSessionID: "s",
                             frameSessionGeneration: 0, frameSequence: 0, frameSurfaceRevision: 0,
                             framePtsSeconds: 0, frameWidth: 64, frameHeight: 36)
if case .failure(.staleAtCommit) = r6 {} else { check(false, "P6 stale lease typed at admission") }
check(rend6.calls == 0, "P6 stale lease triggered NO render work")

// 7. double beginRender: second admission of the same lease fails
let f7 = OverlayFencer()
let good7 = SubtitleOverlayPlan(session: f7.currentIdentity, ptsMs: 0, cues: cues(1), frameWidth: 64, frameHeight: 36)
guard let lease7 = f7.beginPaint(good7) else { check(false, "P7 lease"); exit(1) }
check(f7.beginRender(lease7) && !f7.beginRender(lease7), "P7 beginRender admits exactly once")

// 8. renderer stamp conflict typed + lease finished
let f8 = OverlayFencer(); let rend8 = CountingRenderer(); rend8.prestamp = 999
let pipe8 = OverlayPipeline(fencer: f8, renderer: rend8)
let good8 = SubtitleOverlayPlan(session: f8.currentIdentity, ptsMs: 0, cues: cues(1), frameWidth: 64, frameHeight: 36)
guard let lease8 = pipe8.begin(plan: good8) else { check(false, "P8 lease"); exit(1) }
let r8 = pipe8.renderAndSeal(lease: lease8, plan: good8, ass: nil, frameSessionID: "s",
                             frameSessionGeneration: 0, frameSequence: 0, frameSurfaceRevision: 0,
                             framePtsSeconds: 0, frameWidth: 64, frameHeight: 36)
if case .failure(.rendererStampConflict) = r8 {} else { check(false, "P8 stamp conflict typed") }
check(f8.quiescent, "P8 conflicting lease finished, no stuck accounting")

print(failures.isEmpty ? "PROBE_ALL_PASS" : "PROBE_FAILURES=\(failures)")
