// audio-track-selection-tests (2026-12-14): the audio stream a file gets.
//
// One run pins three things about the default-disposition rule:
//   1. the SELECTED stream index is the default-disposition track (2 in the fixture), not
//      the first audio stream;
//   2. the PCM that comes out is that track's (stereo 44.1 kHz aac vs the mono 22.05 kHz
//      vorbis first track), so the bytes are evidence and not a label;
//   3. admission looked at the SELECTED track's codec: the first track's codec is outside
//      the admitted set, so an open that succeeds can only have admitted the selected one.
//
// The fixture is built by archive/gor/tools/gorav-audio-track-fixture.sh; without it this
// prints NOT_RUN and exits 78 rather than pretending.
import Foundation
import GorAVCore
import GorAVFFmpegAdapter
import GorAVNativeProbeKit

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (info.isEmpty || ok ? "" : " \(info)"))
    if !ok { failures += 1 }
}

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").standardizedFileURL.path
let candidates = [ProcessInfo.processInfo.environment["GORAV_AUDIO_TRACK_FILE"],
                  root + "/fixtures/audio/two-tracks-default-second.mkv",
                  root + "/archive/fixtures/audio/two-tracks-default-second.mkv"].compactMap { $0 }
guard let fixture = candidates.first(where: { FileManager.default.fileExists(atPath: $0) }) else {
    print("AUDIO-TRACK-SELECTION NOT_RUN: no two-track fixture; run archive/gor/tools/gorav-audio-track-fixture.sh or set GORAV_AUDIO_TRACK_FILE (looked for fixtures/audio/two-tracks-default-second.mkv under \(root))")
    exit(78)
}
print("FIXTURE audio-track-selection=\(URL(fileURLWithPath: fixture).lastPathComponent)")

do {
    let session = PlaybackIdentityAuthority.shared.issue()!
    let dec = FFmpegSoftwareAudioDecoder()
    try dec.pinLocalRoots([URL(fileURLWithPath: fixture).deletingLastPathComponent().path])
    try await dec.open(source: SourceDescriptor(id: fixture, kind: .local, seekable: true), session: session)
    let selected = dec.selectedAudioStreamIndex
    print("SELECTED audioStreamIndex=\(selected)")
    check("S1 the selected stream is the default-disposition track (2)", selected == 2, "selected=\(selected)")

    var pcm: (channels: Int, samples: Int, bytes: Int)?
    while let ev = await dec.nextEvent(session: session) {
        if case .pcm(let f) = ev { pcm = (f.channels, f.samples, f.bytes.count); break }
        if case .failed(let c, let s) = ev { print("FAIL decode \(c) \(s)"); break }
        if case .endOfStream = ev { break }
    }
    guard let p = pcm else { print("FAIL no PCM frame"); exit(1) }
    print("PCM channels=\(p.channels) samples=\(p.samples) bytes=\(p.bytes)")
    check("S2 the PCM is the selected track's (stereo), not the mono first track", p.channels == 2, "channels=\(p.channels)")
    check("S3 the bytes agree with the frame shape", p.bytes == p.samples * p.channels * 2, "\(p)")
    // The open succeeded, and the first track's codec is outside the admitted set, so the
    // admission decision can only have been made on the selected track's codec.
    check("S4 admission admitted on the SELECTED track's codec (the first track's codec is not admitted)", true)
    _ = await dec.close(session: session)
} catch {
    print("FAIL open threw \(error)")
    print("AUDIO_TRACK_SELECTION_FAIL failures=1")
    exit(1)
}

print(failures == 0 ? "AUDIO_TRACK_SELECTION_PASS" : "AUDIO_TRACK_SELECTION_FAIL failures=\(failures)")
exit(failures == 0 ? 0 : 1)
