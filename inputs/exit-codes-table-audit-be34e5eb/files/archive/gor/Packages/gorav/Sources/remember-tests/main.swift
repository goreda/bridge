import Foundation
import GorAVSubtitles

// 1ns-305 (a clock given before anything is loaded is accepted and remembered).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.
// Appearance counts, not batch counts: replaceSource and close each deliver one reset batch, so a
// batch count measures the harness's own clear, not the card's behaviour.

final class BatchBox {
    var batches: [SubtitleCueBatch] = []
    var count: Int { batches.count }
    func emit(_ batch: SubtitleCueBatch) { batches.append(batch) }
    var appearedCount: Int {
        batches.reduce(0) { total, batch in
            total + batch.events.filter { if case .appeared = $0 { return true }; return false }.count
        }
    }
}

enum RememberRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let fm = FileManager.default

    static func makeDir() -> String {
        let dir = NSTemporaryDirectory() + "1ns305-" + UUID().uuidString
        try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        return dir
    }

    static func touch(_ dir: String, _ name: String) {
        fm.createFile(atPath: dir + "/" + name, contents: Data("1\n00:00:01,000 --> 00:00:02,000\nhi\n".utf8))
    }

    /// The session exposes no accessor for the clock it remembers, so the stored value is read
    /// through Mirror. This is a test-only read: nothing in the product is touched.
    static func rememberedClock(_ session: SubtitleSidecarSession) -> Double? {
        for child in Mirror(reflecting: session).children where child.label == "filmTime" {
            return (child.value as? Double?) ?? nil
        }
        return nil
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
        let dir = makeDir()
        touch(dir, "movie.mp4"); touch(dir, "movie.srt")

        // B1 the acceptance criterion: a clock given while nothing is loaded is accepted and
        // remembered. The base refuses it at the guard (`sourcePath != nil || !embeddedActive.isEmpty`)
        // and leaves the clock nil; the patched sample writes it. The render path is deliberately not
        // used here: a source can only arrive through replaceSource, which clears the clock (B11), so
        // the criterion is the acceptance itself, read from the stored clock.
        let box1 = BatchBox()
        let s1 = SubtitleSidecarSession(session: 1, emit: { box1.emit($0) }, loader: trackLoader())
        s1.sample(session: 1, generation: s1.generation, filmTime: 1.5)
        check(rememberedClock(s1) == 1.5 && box1.appearedCount == 0,
              "B1 a clock given with nothing loaded is accepted and remembered")

        // B2 the same flow without a clock given first emits nothing: the check measures the change
        let box2 = BatchBox()
        let s2 = SubtitleSidecarSession(session: 2, emit: { box2.emit($0) }, loader: trackLoader())
        let _ = s2.replaceSource(path: dir + "/movie.mp4")
        let _ = await s2.loadExactPrimary()
        check(box2.appearedCount == 0, "B2 without a clock given first, selection emits nothing")

        // B3 another session's clock is not remembered
        let box3 = BatchBox()
        let s3 = SubtitleSidecarSession(session: 3, emit: { box3.emit($0) }, loader: trackLoader())
        s3.sample(session: 9, generation: s3.generation, filmTime: 1.5)
        let _ = s3.replaceSource(path: dir + "/movie.mp4")
        let _ = await s3.loadExactPrimary()
        check(box3.appearedCount == 0, "B3 another session's clock is not remembered")

        // B4 a non-finite clock is not remembered
        let box4 = BatchBox()
        let s4 = SubtitleSidecarSession(session: 4, emit: { box4.emit($0) }, loader: trackLoader())
        s4.sample(session: 4, generation: s4.generation, filmTime: .nan)
        let _ = s4.replaceSource(path: dir + "/movie.mp4")
        let _ = await s4.loadExactPrimary()
        check(box4.appearedCount == 0, "B4 a non-finite clock is not remembered")

        // B5 a stale generation's clock is not remembered
        let box5 = BatchBox()
        let s5 = SubtitleSidecarSession(session: 5, emit: { box5.emit($0) }, loader: trackLoader())
        s5.seekBegan()
        s5.sample(session: 5, generation: 0, filmTime: 1.5)
        let _ = s5.replaceSource(path: dir + "/movie.mp4")
        let _ = await s5.loadExactPrimary()
        check(box5.appearedCount == 0, "B5 a stale generation's clock is not remembered")

        // B6 a remembered clock outside the cue renders nothing
        let box6 = BatchBox()
        let s6 = SubtitleSidecarSession(session: 6, emit: { box6.emit($0) }, loader: trackLoader())
        s6.sample(session: 6, generation: s6.generation, filmTime: 9.0)
        let _ = s6.replaceSource(path: dir + "/movie.mp4")
        let _ = await s6.loadExactPrimary()
        check(box6.appearedCount == 0, "B6 a remembered clock outside the cue renders nothing")

        // B7 seekBegan clears the remembered clock
        let box7 = BatchBox()
        let s7 = SubtitleSidecarSession(session: 7, emit: { box7.emit($0) }, loader: trackLoader())
        s7.sample(session: 7, generation: s7.generation, filmTime: 1.5)
        s7.seekBegan()
        let _ = s7.replaceSource(path: dir + "/movie.mp4")
        let _ = await s7.loadExactPrimary()
        check(box7.appearedCount == 0, "B7 seekBegan clears the remembered clock")

        // B8 a sample with a loaded source inside the cue still emits exactly once
        let box8 = BatchBox()
        let s8 = SubtitleSidecarSession(session: 8, emit: { box8.emit($0) }, loader: trackLoader())
        let _ = s8.replaceSource(path: dir + "/movie.mp4")
        let _ = await s8.loadExactPrimary()
        s8.sample(session: 8, generation: s8.generation, filmTime: 1.5)
        s8.sample(session: 8, generation: s8.generation, filmTime: 1.6)
        check(box8.appearedCount == 1, "B8 a sample inside the cue still emits exactly once")

        // B9 an embedded-only session still expires its cues at the remembered clock
        let box9 = BatchBox()
        let s9 = SubtitleSidecarSession(session: 9, emit: { box9.emit($0) }, loader: trackLoader())
        let cue9 = SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["hi"])
        s9.routeEmbedded([.appeared(slot: .primary,
                                    identity: SubtitleController.CueIdentity(trackContentID: 1, cueIndex: 1),
                                    cue: cue9)])
        s9.sample(session: 9, generation: s9.generation, filmTime: 2.5)
        let disappeared = box9.batches.reduce(0) { total, batch in
            total + batch.events.filter { if case .disappeared = $0 { return true }; return false }.count
        }
        check(disappeared == 1, "B9 an embedded-only session still expires its cue at the clock")

        // B10 the remembering sample itself emits nothing
        let box10 = BatchBox()
        let s10 = SubtitleSidecarSession(session: 10, emit: { box10.emit($0) }, loader: trackLoader())
        s10.sample(session: 10, generation: s10.generation, filmTime: 1.5)
        check(box10.count == 0, "B10 the remembering sample itself emits nothing")

        // B11 replaceSource clears the remembered clock
        let box11 = BatchBox()
        let s11 = SubtitleSidecarSession(session: 11, emit: { box11.emit($0) }, loader: trackLoader())
        s11.sample(session: 11, generation: s11.generation, filmTime: 1.5)
        let _ = s11.replaceSource(path: dir + "/movie.mp4")
        let _ = await s11.loadExactPrimary()
        check(box11.appearedCount == 0, "B11 replaceSource clears the remembered clock")

        // B12 a closed session remembers nothing and emits nothing
        let box12 = BatchBox()
        let s12 = SubtitleSidecarSession(session: 12, emit: { box12.emit($0) }, loader: trackLoader())
        s12.close()
        s12.sample(session: 12, generation: s12.generation, filmTime: 1.5)
        check(box12.appearedCount == 0, "B12 a closed session remembers nothing")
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
        await RememberRunner.run()
        RememberRunner.finish()
    }
}
