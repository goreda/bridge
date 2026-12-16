import Foundation
import GorAVSubtitles

// 1ns-304 (a host clock sample answers: the batch, a quiet frame, or why it was dropped).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

final class BatchBox {
    var batches: [SubtitleCueBatch] = []
    var count: Int { batches.count }
    func emit(_ batch: SubtitleCueBatch) { batches.append(batch) }
}

enum SampleRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let fm = FileManager.default

    static func makeDir() -> String {
        let dir = NSTemporaryDirectory() + "1ns304-" + UUID().uuidString
        try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    static func touch(_ dir: String, _ name: String) {
        fm.createFile(atPath: dir + "/" + name, contents: Data("1\n00:00:01,000 --> 00:00:02,000\nhi\n".utf8))
    }

    static func trackLoader() -> SubtitleSidecarSession.Loader {
        { _ in
            SubtitleTrack.Track(format: "srt",
                                cues: [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["hi"])],
                                styles: [], unsupportedOverrides: [], skippedStyles: [],
                                playResX: nil, playResY: nil)
        }
    }

    @MainActor
    static func run() async {
        // S1 nothing loaded: the sample is refused by name and nothing is emitted
        let box1 = BatchBox()
        let s1 = SubtitleSidecarSession(session: 1, emit: { box1.emit($0) }, loader: trackLoader())
        let a1 = s1.sample(session: 1, generation: s1.generation, filmTime: 1.5)
        check(a1 == .refused(.nothingLoaded) && box1.count == 0,
              "S1 nothing loaded is refused by name and emits nothing")

        // S2 with a selected cue, a sample inside the cue delivers a batch and emits it
        let box2 = BatchBox()
        let d2 = makeDir()
        touch(d2, "movie.mp4"); touch(d2, "movie.srt")
        let s2 = SubtitleSidecarSession(session: 2, emit: { box2.emit($0) }, loader: trackLoader())
        let _ = s2.replaceSource(path: d2 + "/movie.mp4")
        let _ = await s2.loadExactPrimary()
        let base2 = box2.count
        let a2 = s2.sample(session: 2, generation: s2.generation, filmTime: 1.5)
        var s2ok = false
        if case .delivered = a2 { s2ok = box2.count == base2 + 1 }
        check(s2ok, "S2 a sample inside the cue delivers a batch and emits it")

        // S3 a quiet frame is steady and emits nothing more (a moment inside the same cue)
        let before3 = box2.count
        let a3 = s2.sample(session: 2, generation: s2.generation, filmTime: 1.6)
        check(a3 == .steady && box2.count == before3,
              "S3 a quiet frame is steady and emits nothing more")

        // S4 another session's clock is refused with the session it saw
        let before4 = box2.count
        let a4 = s2.sample(session: 9, generation: s2.generation, filmTime: 1.5)
        check(a4 == .refused(.foreignSession(9)) && box2.count == before4,
              "S4 another session's clock is refused with the session it saw")

        // S5 after a seek the old generation is refused with expected and actual
        s2.seekBegan()
        let genAfterSeek = s2.generation
        let before5 = box2.count
        let a5 = s2.sample(session: 2, generation: 0, filmTime: 1.5)
        check(a5 == .refused(.staleGeneration(expected: genAfterSeek, actual: 0)) && box2.count == before5,
              "S5 a stale generation is refused with expected and actual")

        // S6 a NaN clock is refused, matched by case because NaN is not equal to itself
        let before6 = box2.count
        let a6 = s2.sample(session: 2, generation: s2.generation, filmTime: .nan)
        var s6 = false
        if case .refused(.nonFiniteFilmTime) = a6 { s6 = box2.count == before6 }
        check(s6, "S6 a NaN clock is refused and emits nothing")

        // S7 a closed session is refused by name
        let box7 = BatchBox()
        let s7 = SubtitleSidecarSession(session: 7, emit: { box7.emit($0) }, loader: trackLoader())
        s7.close()
        check(s7.sample(session: 7, generation: s7.generation, filmTime: 1.5) == .refused(.closed),
              "S7 a closed session is refused by name")

        // S8 an embedded-only session accepts the clock and answers steady: the sidecar path is empty
        let box8 = BatchBox()
        let s8 = SubtitleSidecarSession(session: 8, emit: { box8.emit($0) }, loader: trackLoader())
        let cue8 = SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["hi"])
        s8.routeEmbedded([.appeared(slot: .primary, identity: SubtitleController.CueIdentity(trackContentID: 1, cueIndex: 1), cue: cue8)])
        let before8 = box8.count
        let a8 = s8.sample(session: 8, generation: s8.generation, filmTime: 1.5)
        check(a8 == .steady && box8.count == before8,
              "S8 an embedded-only session accepts the clock and answers steady")

        // S9 the answer is delivered exactly when the emit closure received a batch
        var agrees = true
        for (session, generation, filmTime) in [(UInt64(2), UInt64(1), 1.5), (UInt64(2), UInt64(1), 5.0),
                                                (UInt64(9), UInt64(1), 1.5), (UInt64(2), UInt64(0), 1.5)] {
            let box = BatchBox()
            let s = SubtitleSidecarSession(session: 2, emit: { box.emit($0) }, loader: trackLoader())
            let _ = s.replaceSource(path: d2 + "/movie.mp4")
            let _ = await s.loadExactPrimary()
            if generation == 0 { s.seekBegan() }
            let before = box.count
            let answer = s.sample(session: session, generation: generation, filmTime: filmTime)
            var delivered = false
            if case .delivered = answer { delivered = true }
            if delivered != (box.count == before + 1) { agrees = false }
        }
        check(agrees, "S9 delivered exactly when the emit closure received a batch")

        // S10 the delivered batch is the batch the emit closure received
        let box10 = BatchBox()
        let s10 = SubtitleSidecarSession(session: 10, emit: { box10.emit($0) }, loader: trackLoader())
        let _ = s10.replaceSource(path: d2 + "/movie.mp4")
        let _ = await s10.loadExactPrimary()
        let a10 = s10.sample(session: 10, generation: s10.generation, filmTime: 1.5)
        var s10ok = false
        if case .delivered(let b) = a10 { s10ok = box10.batches.last == b }
        check(s10ok, "S10 the delivered batch is the batch the emit closure received")

        // S11 a stale generation emits nothing
        let box11 = BatchBox()
        let s11 = SubtitleSidecarSession(session: 11, emit: { box11.emit($0) }, loader: trackLoader())
        let _ = s11.replaceSource(path: d2 + "/movie.mp4")
        let _ = await s11.loadExactPrimary()
        s11.seekBegan()
        let before11 = box11.count
        let _ = s11.sample(session: 11, generation: 0, filmTime: 1.5)
        check(box11.count == before11, "S11 a stale generation emits nothing")

        // S12 a non-finite clock emits nothing
        let before12 = box11.count
        let _ = s11.sample(session: 11, generation: s11.generation, filmTime: .infinity)
        check(box11.count == before12, "S12 a non-finite clock emits nothing")
    }

    static func finish() {
        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main {
    static func main() async {
        await SampleRunner.run()
        SampleRunner.finish()
    }
}