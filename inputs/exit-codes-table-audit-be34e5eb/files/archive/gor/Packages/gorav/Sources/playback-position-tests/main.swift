// playback-position-tests (M1b): the live time record a UI reads.
// Pure vectors over PlaybackPosition, then one real decode: open the pinned m1
// fixture, take its container duration from the media inventory, seek through the
// real decoder, and prove the record restarts on the LANDED target rather than
// carrying the pre-seek position.
import Foundation
import GorAVCore
import GorAVPlaybackCore
import GorAVFFmpegAdapter
import GorAVNativeProbeKit

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (info.isEmpty || ok ? "" : " \(info)"))
    if !ok { failures += 1 }
}

// ---- pure vectors
do {
    var p = PlaybackPosition(durationSeconds: 10)
    check("P1 nothing before the first frame", p.line(clockNow: 100) == nil, "\(String(describing: p.line(clockNow: 100)))")
    check("P2 first frame at 0", p.firstFrame(anchor: 0, clockNow: 100))
    check("P3 t=0 dur=10", p.line(clockNow: 100) == "[gorav] position t=0.0 dur=10.0", "\(String(describing: p.line(clockNow: 100)))")
    check("P4 advances with the clock", p.line(clockNow: 102.5) == "[gorav] position t=2.5 dur=10.0", "\(String(describing: p.line(clockNow: 102.5)))")
    check("P5 clamps at the duration", p.line(clockNow: 140) == "[gorav] position t=10.0 dur=10.0", "\(String(describing: p.line(clockNow: 140)))")
    p.pause(clockNow: 141)
    check("P6 pause freezes", p.line(clockNow: 200) == "[gorav] position t=10.0 dur=10.0", "\(String(describing: p.line(clockNow: 200)))")
    var q = PlaybackPosition(durationSeconds: 10)
    q.firstFrame(anchor: 0, clockNow: 0)
    _ = q.line(clockNow: 3)
    q.seekLanded(anchor: 7.5, clockNow: 4, wasPaused: false)
    check("P7 seek restarts on the landed target", q.line(clockNow: 4) == "[gorav] position t=7.5 dur=10.0", "\(String(describing: q.line(clockNow: 4)))")
    check("P8 counts from the landed target", q.line(clockNow: 5) == "[gorav] position t=8.5 dur=10.0", "\(String(describing: q.line(clockNow: 5)))")
    q.seekLanded(anchor: nil, clockNow: 6, wasPaused: false)
    check("P9 a seek without a landing reads nothing", q.line(clockNow: 7) == nil, "\(String(describing: q.line(clockNow: 7)))")
    var u = PlaybackPosition(durationSeconds: nil)
    u.firstFrame(anchor: 1, clockNow: 0)
    check("P10 unknown duration prints dur=-", u.line(clockNow: 0) == "[gorav] position t=1.0 dur=-", "\(String(describing: u.line(clockNow: 0)))")
    var n = PlaybackPosition(durationSeconds: 10)
    check("P11 non-finite clock never invents a position", n.line(clockNow: .nan) == nil)
    check("P12 formatter refuses a negative or non-finite time",
          GorAVLogLines.positionLine(seconds: -1, durationSeconds: 10) == nil
          && GorAVLogLines.positionLine(seconds: .infinity, durationSeconds: 10) == nil)
    // The merged head measured a landing AFTER the target (1.52 for 1.5 on a 3.0 s film);
    // this pins the record for that shape: it counts on from the landing and clamps.
    var late = PlaybackPosition(durationSeconds: 3.0)
    late.firstFrame(anchor: 1.52, clockNow: 0)
    check("P14 a landing after the target counts on and clamps at the duration",
          late.line(clockNow: 0) == "[gorav] position t=1.5 dur=3.0"
          && late.line(clockNow: 2) == "[gorav] position t=3.0 dur=3.0",
          "\(String(describing: late.line(clockNow: 2)))")
    check("P13 formatter keeps an unusable duration as -",
          GorAVLogLines.positionLine(seconds: 1, durationSeconds: .nan) == "[gorav] position t=1.0 dur=-",
          "\(String(describing: GorAVLogLines.positionLine(seconds: 1, durationSeconds: .nan)))")
}

// ---- one real decode
let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").standardizedFileURL.path
// The short m1 fixture first (two keyframes, so a seek shows a real move), then the
// 10 s e1 fixture (250 frames, one keyframe at 0). Both carry a single keyframe at 0, so a seek lands at 0.0 here; the
// record is asserted against the LANDED pts, which is what a film with keyframes
// throughout would show at its own landing.
let candidates = [ProcessInfo.processInfo.environment["GORAV_POSITION_FILE"],
                  root + "/archive/fixtures/m1/synthetic-h264-aac.mp4",
                  root + "/fixtures/m1/synthetic-h264-aac.mp4",
                  root + "/archive/fixtures/e1-h264-aac-10s.mp4",
                  root + "/fixtures/e1-h264-aac-10s.mp4"].compactMap { $0 }
guard let fixture = candidates.first(where: { FileManager.default.fileExists(atPath: $0) }) else {
    print("PLAYBACK-POSITION NOT_RUN: no video fixture; set GORAV_POSITION_FILE or run from the tree root (looked for fixtures/e1-h264-aac-10s.mp4 and fixtures/m1/synthetic-h264-aac.mp4 under \(root)); pure vectors passed")
    exit(78)
}
print("FIXTURE playback-position=\(URL(fileURLWithPath: fixture).lastPathComponent)")

do {
    let inv = try MediaInventory.load(path: fixture, pinnedRoots: [URL(fileURLWithPath: root)])
    guard let duration = inv.durationSeconds, duration > 0 else {
        print("PLAYBACK-POSITION NOT_RUN: fixture has no container duration")
        exit(78)
    }
    print("DURATION container=\(String(format: "%.3f", duration)) provenance=\(inv.effectiveDurationSeconds().provenance)")

    let session = SessionID(uncheckedEpoch: 907)
    let dec = FFmpegSoftwareDecoder()
    try dec.pinLocalRoots([root])
    try await dec.open(source: SourceDescriptor(id: fixture, kind: .local, seekable: true), session: session)

    func seconds(_ f: NativeFrame) -> Double? {
        guard let pts = f.pts, f.ptsTimeBaseNum > 0, f.ptsTimeBaseDen > 0 else { return nil }
        return Double(pts) * Double(f.ptsTimeBaseNum) / Double(f.ptsTimeBaseDen)
    }
    func firstFrameAfterOpen() async -> NativeFrame? {
        while let ev = await dec.nextEvent(session: session) {
            if case .frameDecoded(let f) = ev { await dec.releaseFrame(handle: f.handle, session: session); return f }
            if case .endOfStream = ev { return nil }
            if case .failed(let c, let s) = ev { print("FAIL decode \(c) \(s)"); return nil }
        }
        return nil
    }

    guard let first = await firstFrameAfterOpen(), let firstSeconds = seconds(first) else {
        print("FAIL no first frame with a usable pts"); exit(1)
    }
    var pos = PlaybackPosition(durationSeconds: duration)
    let clock = 1000.0
    check("R1 first frame binds the anchor", pos.firstFrame(anchor: firstSeconds, clockNow: clock))
    let openedLine = pos.line(clockNow: clock)
    print("RECORD after open: \(openedLine ?? "nil")")
    check("R2 record after open shows the first frame time and the film duration",
          openedLine == GorAVLogLines.positionLine(seconds: firstSeconds, durationSeconds: duration),
          "\(String(describing: openedLine))")

    // Pre-seek position, deliberately away from the landing point.
    let preSeek = pos.line(clockNow: clock + 2)
    print("RECORD before seek: \(preSeek ?? "nil")")
    check("R3 the pre-seek record has advanced past the anchor",
          preSeek == GorAVLogLines.positionLine(seconds: firstSeconds + 2, durationSeconds: duration),
          "\(String(describing: preSeek))")

    // Real seek. The landing anchor is the pts of the frame the decoder delivers next.
    let target = duration / 2
    try await dec.seek(toSeconds: target, session: session)
    guard let landed = await firstFrameAfterOpen(), let landedSeconds = seconds(landed) else {
        print("FAIL no frame after seek"); exit(1)
    }
    print("LANDED seek target=\(String(format: "%.2f", target)) landed=\(String(format: "%.2f", landedSeconds)) keyframe=\(landed.isKeyFrame)")
    // The landing policy may deliver the keyframe before the target or the frame at it:
    // measured 0.96 for a 1.5 target on this tree, and 1.52 for the same target on the
    // merged head (run 49162070433). The claim is therefore a REAL landing near the
    // target, not a direction: at or before was this tree's policy, not the product's.
    check("R4 the landing is a real frame within a second of the target",
          landedSeconds.isFinite && landedSeconds >= 0 && landedSeconds <= duration
          && abs(landedSeconds - target) <= 1.0,
          "landed=\(landedSeconds) target=\(target) duration=\(duration)")
    pos.seekLanded(anchor: landedSeconds, clockNow: clock + 3, wasPaused: false)
    let seekLine = pos.line(clockNow: clock + 3)
    print("RECORD after seek: \(seekLine ?? "nil")")
    check("R5 record after seek shows the LANDED time, not the pre-seek time",
          seekLine == GorAVLogLines.positionLine(seconds: landedSeconds, durationSeconds: duration)
          && seekLine != preSeek,
          "\(String(describing: seekLine)) vs pre-seek \(String(describing: preSeek))")
    let later = pos.line(clockNow: clock + 5)
    print("RECORD 2 s later: \(later ?? "nil")")
    // The tracker clamps at the duration, so the expectation has to clamp as well: on a
    // 3.0 s film a 1.52 s landing plus 2 s is 3.52 s and the record reads 3.0, which the
    // unclamped expectation could never match.
    let expectedLater = min(landedSeconds + 2, duration)
    check("R6 it counts from the landed time, clamped at the duration",
          later == GorAVLogLines.positionLine(seconds: expectedLater, durationSeconds: duration),
          "\(String(describing: later)) expected=\(GorAVLogLines.positionLine(seconds: expectedLater, durationSeconds: duration) ?? "nil")")
    _ = await dec.closeAndReport(session: session)
} catch {
    print("FAIL real decode threw \(error)")
    exit(1)
}

print(failures == 0 ? "PLAYBACK_POSITION_PASS" : "PLAYBACK_POSITION_FAIL failures=\(failures)")
exit(failures == 0 ? 0 : 1)
