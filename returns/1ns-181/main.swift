import Foundation
import GorAVSubtitles

// 1ns-181 test-first host: embedded subtitle session side (card 1ns-181, lab 1ns).
// Written from the public sources of snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// and returns/in2-144, returns/in2-57, returns/in2-65. NOT_RUN: no toolchain on this
// machine; in2 compiles and runs. Names in2-150 adds and this host checks against:
//   embeddedStreamCodec(_ codecID: String, extradata: Data?) -> (EmbeddedCueDecoder.Codec, Data?)?
//   SubtitleSidecarSession.applyEmbedded(_ events: [CueOutputEvent])
// E4 needs the in2-144-patched FFmpegSoftwareDecoder.swift path as arguments[1].

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

@MainActor final class Capture {
    var batches: [SubtitleCueBatch] = []
    var render: SubtitleCueConsumer
    init(_ session: UInt64) { render = SubtitleCueConsumer(session: session) }
    func accept(_ batch: SubtitleCueBatch) { batches.append(batch); _ = render.consume(batch) }
}

// E1 the chosen stream picks the matching codec and header.
check("E1-codec-srt", embeddedStreamCodec("srt", extradata: nil)?.0 == .srt)
check("E1-codec-subrip-alias", embeddedStreamCodec("subrip", extradata: nil)?.0 == .srt)
do {
    let header = Data("[Script Info]\nTitle: t\n".utf8)
    let picked = embeddedStreamCodec("ass", extradata: header)
    check("E1-codec-ass-with-header", picked?.0 == .ass && picked?.1 == header)
}
check("E1-codec-webvtt", embeddedStreamCodec("webvtt", extradata: nil)?.0 == .webvtt)
check("E1-unknown-codec-not-chosen", embeddedStreamCodec("hdmv_pgs_subtitle", extradata: nil) == nil)

// E2 a packet becomes an .appeared event with the in2-57 identity default, and the
// session entry routes it to the primary slot.
let cap = Capture(91)
let owner = SubtitleSidecarSession(session: 91, emit: { cap.accept($0) })
let decoder = EmbeddedCueDecoder(codec: .srt, header: nil) // in2-57 defaults: slot .primary, trackContentID 0
let events = decoder.cues(payload: Data("hello embedded\n".utf8), pts: 10, duration: 2)
if events.count == 1, case .appeared(let slot, let identity, let cue) = events[0] {
    check("E2-packet-becomes-one-appeared", true)
    check("E2-identity-default", slot == .primary && identity.trackContentID == 0 && identity.cueIndex == 1)
    check("E2-cue-times-pts-exact", cue.startSeconds == 10 && cue.endSeconds == 12)
    owner.applyEmbedded(events)
    owner.sample(session: 91, generation: owner.generation, filmTime: 11)
    check("E2-session-renders-embedded-cue", cap.render.primary?.cue.text == "hello embedded")
    // E3 a clear comes from the clock side: no .disappeared is emitted from the
    // packet path; only a clock sample past the window clears.
    let packetSideDisappeared = cap.batches.flatMap { $0.events }.contains { event in
        if case .disappeared = event { return true }
        return false
    }
    check("E3-no-disappear-from-packet-side", !packetSideDisappeared)
    owner.sample(session: 91, generation: owner.generation, filmTime: 13.5)
    check("E3-clear-from-clock-side", cap.render.primary == nil)
} else {
    check("E2-packet-becomes-one-appeared", false)
}

// E4 a nil sink leaves the demux drop unchanged: static check on the in2-144-patched
// FFmpegSoftwareDecoder.swift (drop site :1383, tap :104 of that patch).
if CommandLine.arguments.count > 1,
   let s = try? String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8) {
    check("E4-nil-sink-frees-as-before",
          s.contains("subtitlePacketSink") && s.contains("av_packet_free(&newPacket)"))
} else {
    print("FAIL E4-nil-sink-frees-as-before | pass the in2-144-patched FFmpegSoftwareDecoder.swift path as arguments[1]")
    failed += 1
}

// E5 sidecar subtitles still work with no embedded stream (embedded entries never called).
let sidecarDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: sidecarDirectory, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: sidecarDirectory) }
func file(_ name: String, _ text: String) throws -> String {
    let p = sidecarDirectory.appendingPathComponent(name)
    try text.write(to: p, atomically: true, encoding: .utf8)
    return p.path
}
let videoPath = try file("film.mp4", "local fixture marker")
let exactSRT = try file("film.srt", "1\n00:00:01,000 --> 00:00:03,000\nexact cue\n")
let cap5 = Capture(92)
let owner5 = SubtitleSidecarSession(session: 92, emit: { cap5.accept($0) })
check("E5-sidecar-source", owner5.replaceSource(path: videoPath) == nil)
check("E5-sidecar-selects-exact", await owner5.loadExactPrimary() == .selected(path: exactSRT, slot: .primary))
owner5.sample(session: 92, generation: owner5.generation, filmTime: 1.5)
check("E5-sidecar-cue-unaffected", cap5.render.primary?.cue.text == "exact cue")

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
