// d4 rung 1 tests (architect gorav night queue item 7, owner block 190):
// the single admission table is the only source of truth; both legacy
// surfaces forward to it; the probe evaluate() contract is unchanged by the
// collapse. Pure logic, no media: NOT_RUN does not apply here.
import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore   // AtomicU64, the tally's single owner (Package.swift:212)
import CFFmpeg

var failures = 0
var envSkips = 0
func check(_ cond: Bool, _ name: String, _ detail: String = "") {
    if cond { print("PASS \(name)") } else { failures += 1; print("FAIL \(name) \(detail)") }
}

// A1: table contents are exact. arch-196t r2 item 4a (2026-11-15) widened
// the probe-era profile to the real-media matrix: mpegts container; audio
// dts/ac3/eac3/opus/flac/truehd/mp3; video av1/vp9.
check(AdmissionTable.containers == ["mov,mp4,m4a,3gp,3g2,mj2", "matroska,webm", "mpegts", "wav", "hevc", "h264"], "A1 containers exact")
check(AdmissionTable.muxedContainers == ["mov,mp4,m4a,3gp,3g2,mj2", "matroska,webm", "mpegts"], "A1 muxedContainers exact")
check(AdmissionTable.probeContainers == ["mov,mp4,m4a,3gp,3g2,mj2", "matroska,webm", "mpegts", "hevc", "h264"], "A1 probeContainers exact (no wav, raw video admitted)")
check(AdmissionTable.videoCodecs == ["mpeg4", "h264", "hevc", "av1", "vp9"], "A1 videoCodecs exact")
check(AdmissionTable.audioCodecs == ["pcm_s16le", "aac", "dts", "ac3", "eac3", "opus", "flac", "truehd", "mp3"], "A1 audioCodecs exact")
check(AdmissionTable.hardwareAttemptCodecs == ["h264", "hevc"], "A1 hardwareAttemptCodecs exact (widening does not change hw policy)")

// A2: shape invariants the two consumers implicitly relied on.
check(AdmissionTable.probeContainers.isSubset(of: AdmissionTable.containers), "A2 probe set is a subset of the adapter set")
check(AdmissionTable.muxedContainers.isSubset(of: AdmissionTable.containers), "A2 muxed set is a subset of the adapter set")
check(AdmissionTable.hardwareAttemptCodecs.isSubset(of: AdmissionTable.videoCodecs), "A2 hw-attempt set is a subset of the video set")


// A4: function parity across the matrix, both surfaces, including the env override.
let matrix: [(String, String, Bool)] = [
    ("mov,mp4,m4a,3gp,3g2,mj2", "aac", true),
    ("matroska,webm", "pcm_s16le", true),
    ("wav", "pcm_s16le", false),          // wav is adapter-only, never a muxed shape
    ("mov,mp4,m4a,3gp,3g2,mj2", "mp3", true),   // arch-196t r2: mp3 admitted
    ("matroska,webm", "dts", true),             // arch-196t r2: owner regression case
    ("mpegts", "ac3", true),                    // arch-196t r2: mpegts admitted
    ("mpegts", "eac3", true),
    ("matroska,webm", "truehd", true),
    ("mov,mp4,m4a,3gp,3g2,mj2", "flac", true),
    ("matroska,webm", "opus", true),
    ("avi", "aac", false),
    ("mov,mp4,m4a,3gp,3g2,mj2", "vorbis", false), // still outside the matrix
]
for (c, a, want) in matrix {
    check(AdmissionTable.isAdmittedMuxedAudio(container: c, audioCodec: a) == want, "A4 table muxed \(c)/\(a)")
}
check(AdmissionTable.shouldAttemptHardware(videoCodec: "h264", environment: [:]), "A4 h264 attempts hw")
check(AdmissionTable.shouldAttemptHardware(videoCodec: "hevc", environment: [:]), "A4 hevc attempts hw")
check(!AdmissionTable.shouldAttemptHardware(videoCodec: "mpeg4", environment: [:]), "A4 mpeg4 stays software")
check(!AdmissionTable.shouldAttemptHardware(videoCodec: "av1", environment: [:]), "A4 av1 stays software-by-policy")
check(!AdmissionTable.shouldAttemptHardware(videoCodec: "h264", environment: ["GORAV_L3_DISABLE_HW": "1"]), "A4 env override forces software")

// A5: probe evaluate() contract unchanged by the collapse.
let policy = DemuxerPolicy()
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264"), "A5 video-only mov admitted")
check(policy.evaluate(containerName: "matroska,webm", videoCodecName: "hevc", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "aac") == .admit(container: "matroska,webm", videoCodec: "hevc"), "A5 muxed mkv hevc+aac admitted")
if case .reject = policy.evaluate(containerName: "wav", videoCodecName: nil, videoStreamCount: 0, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "pcm_s16le") {} else { check(false, "A5 wav rejected at probe (probe set is stricter)") ; }
check(true, "A5 wav rejected at probe (probe set is stricter)")
if case .reject = policy.evaluate(containerName: "avi", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) {} else { check(false, "A5 unknown container rejected") }
check(true, "A5 unknown container rejected")
if case .reject = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 1) {} else { check(false, "A5 other streams rejected pre-decode") }
check(true, "A5 other streams rejected pre-decode")
// Owner blocker 2026-12-14: a film with several audio streams is admitted on the SELECTED
// (first) audio stream's profile; track selection is deferred, so the count is not the rule.
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 2, otherStreamCount: 0, audioCodecName: "aac") == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264"), "A5 two audio streams admitted on the selected aac track")
if case .reject = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 2, otherStreamCount: 0, audioCodecName: "vorbis") {} else { check(false, "A5 two audio streams with a non-admitted selected codec rejected") }
check(true, "A5 two audio streams with a non-admitted selected codec rejected")
if case .reject = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "vorbis") {} else { check(false, "A5 non-admitted muxed audio rejected") }
check(true, "A5 non-admitted muxed audio rejected")
// arch-196t r2 regression rows: the owner's refusal case and its siblings.
check(policy.evaluate(containerName: "matroska,webm", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "dts") == .admit(container: "matroska,webm", videoCodec: "h264"), "A5 owner case mkv+dts admitted")
check(policy.evaluate(containerName: "matroska,webm", videoCodecName: "hevc", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "dts") == .admit(container: "matroska,webm", videoCodec: "hevc"), "A5 mkv hevc+dts admitted")
check(policy.evaluate(containerName: "mpegts", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "ac3") == .admit(container: "mpegts", videoCodec: "h264"), "A5 ts h264+ac3 admitted")
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "av1", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "av1"), "A5 av1 video admitted")
check(policy.evaluate(containerName: "matroska,webm", videoCodecName: "vp9", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "opus") == .admit(container: "matroska,webm", videoCodec: "vp9"), "A5 mkv vp9+opus admitted")
// Subtitle streams are admitted (routed to seams on the playback path), not
// counted as "other"; unknown stream types still refuse.
check(policy.evaluate(containerName: "matroska,webm", videoCodecName: "hevc", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, subtitleStreamCount: 1, audioCodecName: "dts") == .admit(container: "matroska,webm", videoCodec: "hevc"), "A5 mkv+PGS subtitle stream admitted")
if case .reject = policy.evaluate(containerName: "matroska,webm", videoCodecName: "hevc", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 1, subtitleStreamCount: 1, audioCodecName: "dts") {} else { check(false, "A5 unknown stream still rejected beside subtitles") }
check(true, "A5 unknown stream still rejected beside subtitles")
if case .reject = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "wmv3", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) {} else { check(false, "A5 wmv3 video refused") }
check(true, "A5 wmv3 video refused")


// A6: the audio open admission rule as one pure table function. The audio
// decoder's open guard calls exactly this function; the cases pin the wav
// profile, the muxed profile, and the refused shapes around them.
check(AdmissionTable.audioOpenAdmitted(container: "wav", audioCount: 1, videoCount: 0, otherCount: 0, audioCodec: "pcm_s16le", videoCodec: nil), "A6 wav pcm_s16le 1/0/0 admitted")
check(!AdmissionTable.audioOpenAdmitted(container: "wav", audioCount: 1, videoCount: 0, otherCount: 0, audioCodec: "mp3", videoCodec: nil), "A6 wav non-pcm codec refused")
check(AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264"), "A6 mov 1/1/0 table codecs admitted")
check(!AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 0, otherCount: 0, audioCodec: "aac", videoCodec: nil), "A6 m4a audio-only refused")
check(!AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 0, otherCount: 0, audioCodec: "mp3", videoCodec: nil), "A6 mp3 audio-only refused")
check(!AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 0, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264"), "A6 0/1/0 refused")
// 2026-12-14: the count is not the rule, the SELECTED track's profile is. A second audio
// stream no longer refuses a film whose selected track is admitted; a selected track whose
// codec is outside the admitted set still refuses.
check(AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 2, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264"), "A6 two audio streams admitted on the selected aac track")
check(!AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 2, videoCount: 1, otherCount: 0, audioCodec: "vorbis", videoCodec: "h264"), "A6 two audio streams refused when the selected track's codec is not admitted")
// The decoder's muxed origin profile (referenceIsVideo) and the admission
// rule's muxed branch are one pure function; these cases pin that the two
// decisions agree on both an admitted and a refused video codec.
check(AdmissionTable.isMuxedAudioProfile(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264"), "A6 muxed profile mov 1/1/0 table codecs admitted")
check(!AdmissionTable.isMuxedAudioProfile(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "mjpeg"), "A6 muxed profile refuses non-table video codec")
check(AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264") == AdmissionTable.isMuxedAudioProfile(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "h264"), "A6 admission decision equals muxed profile (admitted codec)")
check(AdmissionTable.audioOpenAdmitted(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "mjpeg") == AdmissionTable.isMuxedAudioProfile(container: "mov,mp4,m4a,3gp,3g2,mj2", audioCount: 1, videoCount: 1, otherCount: 0, audioCodec: "aac", videoCodec: "mjpeg"), "A6 admission decision equals muxed profile (refused codec)")

// ---- B-block (queue 30, d4 rung 2): source-class axis, local first. A-block above is untouched.
check(AdmissionTable.isAdmittedSource(kind: .local), "B1 local admitted")
check(AdmissionTable.admittedSourceKinds == [.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg], "B1 admitted source kinds exact (local + remote + iptv + webTorrent + ytdl + archiveOrg)")
check(!AdmissionTable.isAdmittedRemoteURL("file:///tmp/x"), "B2 remote kind alone does not admit a non-http URL")
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .local) == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264"), "B3 local kind passes policy")
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264"), "B4 nil source kind keeps the A-block behavior")

// B5/B6: real fixtures through FFmpegSoftwareDecoder.open.
let cwd = FileManager.default.currentDirectoryPath
var epoch: UInt64 = 100
for name in ["seekcheck-src.mp4", "clip-bbb-10s.mov"] {
    let path = "\(cwd)/fixtures/\(name)"
    guard FileManager.default.fileExists(atPath: path) else { check(false, "B5 fixture present \(name)", path); continue }
    epoch += 1
    let d = FFmpegSoftwareDecoder()
    do {
        try d.pinLocalRoots(["\(cwd)/fixtures"])
        try await d.open(source: SourceDescriptor(id: path, kind: .local, seekable: true), session: SessionID(uncheckedEpoch: epoch))
        check(true, "B5 local open reaches the decoder \(name)")
        await d.close(session: SessionID(uncheckedEpoch: epoch))
    } catch { check(false, "B5 local open reaches the decoder \(name)", "\(error)") }
    epoch += 1
    let d2 = FFmpegSoftwareDecoder()
    do {
        try d2.pinLocalRoots(["\(cwd)/fixtures"])
        try await d2.open(source: SourceDescriptor(id: path, kind: .remote, seekable: true), session: SessionID(uncheckedEpoch: epoch))
        check(false, "B6 remote kind rejected before any network access \(name)", "open succeeded")
    } catch let e as FFmpegSoftwareDecoder.OpenError {
        if case .rejected(let m) = e { check(m.contains("remote scheme not admitted"), "B6 remote kind with a scheme-less local path rejected by the admission decision, not I/O \(name)", m) }
        else { check(false, "B6 remote kind rejected by the admission decision \(name)", "\(e)") }
    } catch { check(false, "B6 remote kind rejected by the admission decision \(name)", "\(error)") }
}


// ---- H-block (G-053): raw elementary streams (hevc, h264) are admitted and play
// in the decoder's output order, while a container whose own timestamps regress is
// still refused. dovi81-decode-order.mp4 is a remux of the L6 dv81 stream with
// decode-order timestamps: has_b_frames=2, 48 pts regressions over 94 frames.
check(AdmissionTable.containers.contains("hevc") && AdmissionTable.containers.contains("h264"),
      "H1 raw hevc and h264 are admitted containers")
check(AdmissionTable.probeContainers.isSuperset(of: AdmissionTable.rawVideoContainers),
      "H1 probe containers admit the raw video set")
let rawVerdict = policy.evaluate(containerName: "hevc", videoCodecName: "hevc", videoStreamCount: 1,
                                 audioStreamCount: 0, otherStreamCount: 0)
if case .admit = rawVerdict { check(true, "H2 raw hevc passes demux admission") }
else { check(false, "H2 raw hevc passes demux admission", "\(rawVerdict)") }

do {
    epoch += 1
    let sid = SessionID(uncheckedEpoch: epoch)
    let d = FFmpegSoftwareDecoder()
    try d.pinLocalRoots(["\(cwd)/fixtures"])
    try await d.open(source: SourceDescriptor(id: "\(cwd)/fixtures/dv81.hevc", kind: .local, seekable: true), session: sid)
    var frames = 0, ordered = true, done = false, failure = ""
    var lastPTS: Int64?
    while !done, let event = await d.nextEvent(session: sid) {
        switch event {
        case .frameDecoded(let frame):
            frames += 1
            if case .success(let ob) = await d.observeRetainedFrame(handle: frame.handle, session: sid), let p = ob.pts {
                if let last = lastPTS, p < last { ordered = false }
                lastPTS = p
            }
            await d.releaseFrame(handle: frame.handle, session: sid)
        case .endOfStream: done = true
        case .failed(let code, let summary): failure = "\(code) \(summary)"; done = true
        default: break
        }
    }
    check(failure.isEmpty, "H3 raw hevc decodes without a terminal", failure)
    check(frames > 0, "H3 raw hevc plays frames \(frames)")
    check(ordered, "H3 delivered pts never regress on a raw stream")
    check(d.rpuNALCount > 0, "H4 RPU side data on the raw stream \(d.rpuNALCount)")
    await d.close(session: sid)
} catch { check(false, "H3 raw hevc open", "\(error)") }

do {
    epoch += 1
    let sid = SessionID(uncheckedEpoch: epoch)
    let d = FFmpegSoftwareDecoder()
    try d.pinLocalRoots(["\(cwd)/fixtures"])
    try await d.open(source: SourceDescriptor(id: "\(cwd)/fixtures/dovi81-decode-order.mp4", kind: .local, seekable: true), session: sid)
    var fault = 0, done = false
    while !done, let event = await d.nextEvent(session: sid) {
        switch event {
        case .frameDecoded(let frame): await d.releaseFrame(handle: frame.handle, session: sid)
        case .endOfStream: done = true
        case .failed(let code, _): fault = code; done = true
        default: break
        }
    }
    check(fault == -24, "H5 unordered container still refused with -24, got \(fault)")
    await d.close(session: sid)
} catch { check(false, "H5 unordered open", "\(error)") }

// ---- C-block (queue 31, d4 rung 3): http source class behind a scheme allowlist. A and B above keep their checks (B1/B2/B6 edited, see report).
check(AdmissionTable.admittedRemoteSchemes == ["http", "https"], "C1 scheme allowlist exact")
check(AdmissionTable.isAdmittedRemoteURL("http://127.0.0.1:8901/clip-bbb-10s.mov"), "C1 http:// admitted")
check(AdmissionTable.isAdmittedRemoteURL("https://example.invalid/x.mov"), "C1 https:// admitted")
check(AdmissionTable.isAdmittedRemoteURL("HTTP://127.0.0.1/x.mov"), "C1 scheme match is case-insensitive")
for u in ["ftp://h/x.mov", "file:///tmp/x.mov", "rtmp://h/x", "x.mov", "/tmp/x.mov"] {
    check(!AdmissionTable.isAdmittedRemoteURL(u), "C2 \(u) rejected")
    let d = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1,
                            audioStreamCount: 0, otherStreamCount: 0, sourceKind: .remote, sourceURL: u)
    let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
    if case .reject(let reason) = d { check(reason.contains(named), "C2 \(u) rejection names the scheme \(named)", reason) } else { check(false, "C2 \(u) rejected by policy") }
}
check(policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .remote, sourceURL: "http://127.0.0.1:8901/a.mov") == .admit(container: "mov,mp4,m4a,3gp,3g2,mj2", videoCodec: "h264"), "C2 policy admits remote http")

let httpURL = "http://127.0.0.1:8901/clip-bbb-10s.mov"
epoch += 1
let dr = FFmpegSoftwareDecoder()
var c4Admission = true
var c4Info = "open ok"
do {
    try await dr.open(source: SourceDescriptor(id: httpURL, kind: .remote, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    await dr.close(session: SessionID(uncheckedEpoch: epoch))
} catch let e as FFmpegSoftwareDecoder.OpenError {
    c4Info = "\(e)"
    if case .rejected(let m) = e, m.contains("not admitted") || m.contains("local sources only") { c4Admission = false }
} catch { c4Info = "\(error)" }
check(c4Admission, "C4 http URL passes admission and the open reaches the decoder (decode outcome out of scope)", c4Info)
print("INFO C4 open outcome after admission: \(c4Info)")
// C2b: remote ftp/file/rtmp opens are rejected by the adapter before any I/O.
for u in ["ftp://127.0.0.1/x.mov", "file:///etc/hostname", "rtmp://127.0.0.1/x"] {
    epoch += 1
    let du = FFmpegSoftwareDecoder()
    do {
        try await du.open(source: SourceDescriptor(id: u, kind: .remote, seekable: true), session: SessionID(uncheckedEpoch: epoch))
        check(false, "C2b adapter rejects remote \(u)", "open succeeded")
    } catch let e as FFmpegSoftwareDecoder.OpenError {
        let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
        if case .rejected(let m) = e { check(m.contains("remote scheme not admitted: \(named)"), "C2b adapter rejects remote \(u) naming the scheme", m) }
        else { check(false, "C2b adapter rejects remote \(u)", "\(e)") }
    } catch { check(false, "C2b adapter rejects remote \(u)", "\(error)") }
}

// ---- D-block (queue 32, d4 rung 4): iptv source class behind the same http/https allowlist. Admission decision only; no HLS/.m3u8 or IPTV decode claim.
let mp4c = "mov,mp4,m4a,3gp,3g2,mj2"
check(AdmissionTable.isAdmittedSource(kind: .iptv), "D1 iptv kind admitted by table")
check(AdmissionTable.isAdmittedRemoteURL("http://127.0.0.1:8901/clip-bbb-10s.mov") && AdmissionTable.isAdmittedRemoteURL("https://example.invalid/x"), "D1 iptv uses the http/https allowlist")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .iptv, sourceURL: "http://127.0.0.1:8901/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "D1 policy admits iptv http")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .iptv, sourceURL: "https://example.invalid/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "D1 policy admits iptv https")
for u in ["ftp://127.0.0.1/x", "file:///etc/hostname", "rtmp://127.0.0.1/x", "rtsp://127.0.0.1/x", "plain-id-no-scheme"] {
    let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
    check(!AdmissionTable.isAdmittedRemoteURL(u), "D2 iptv \(u) not on allowlist")
    let d = policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .iptv, sourceURL: u)
    if case .reject(let reason) = d { check(reason.contains("iptv scheme not admitted: \(named)"), "D2 iptv \(u) policy rejection names kind and scheme", reason) } else { check(false, "D2 iptv \(u) rejected by policy") }
}
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .iptv) == .reject(reason: "iptv source without a URL"), "D2 iptv without a URL rejected")
check(AdmissionTable.schemeGatedKinds == [.remote, .iptv, .webTorrent, .ytdl, .archiveOrg], "D3 scheme-gated kinds exact")
for u in ["ftp://127.0.0.1/x.mov", "file:///etc/hostname", "rtmp://127.0.0.1/x"] {
    epoch += 1
    let di = FFmpegSoftwareDecoder()
    do {
        try await di.open(source: SourceDescriptor(id: u, kind: .iptv, seekable: true), session: SessionID(uncheckedEpoch: epoch))
        check(false, "D3 adapter rejects iptv \(u)", "open succeeded")
    } catch let e as FFmpegSoftwareDecoder.OpenError {
        let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
        if case .rejected(let m) = e { check(m.contains("iptv scheme not admitted: \(named)"), "D3 adapter rejects iptv \(u) naming kind and scheme", m) }
        else { check(false, "D3 adapter rejects iptv \(u)", "\(e)") }
    } catch { check(false, "D3 adapter rejects iptv \(u)", "\(error)") }
}
epoch += 1
let dpt = FFmpegSoftwareDecoder()
var d4Admission = true
var d4Info = "open ok"
do {
    try await dpt.open(source: SourceDescriptor(id: httpURL, kind: .iptv, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    await dpt.close(session: SessionID(uncheckedEpoch: epoch))
} catch let e as FFmpegSoftwareDecoder.OpenError {
    d4Info = "\(e)"
    if case .rejected(let m) = e, m.contains("not admitted") || m.contains("local sources only") { d4Admission = false }
} catch { d4Info = "\(error)" }
check(d4Admission, "D4 iptv http URL passes admission and the open reaches the decoder (decode outcome out of scope)", d4Info)
print("INFO D4 open outcome after admission: \(d4Info)")
// ---- E-block (queue 33, d4 rung 5): webTorrent source class behind the same http/https allowlist (id is an HTTP(S) URL via the wt_server bridge). D5 of rung 4 (webTorrent rejected) flips to admitted. Admission decision only; no torrent/bridge decode claim.
check(AdmissionTable.isAdmittedSource(kind: .webTorrent), "E1 webTorrent kind admitted by table (D5 flipped)")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .webTorrent, sourceURL: "http://127.0.0.1:8901/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "E1 policy admits webTorrent http")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .webTorrent, sourceURL: "https://example.invalid/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "E1 policy admits webTorrent https")
for u in ["ftp://127.0.0.1/x", "file:///etc/hostname", "rtmp://127.0.0.1/x", "magnet://x", "plain-id-no-scheme"] {
    let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
    let d = policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .webTorrent, sourceURL: u)
    if case .reject(let reason) = d { check(reason.contains("webTorrent scheme not admitted: \(named)"), "E2 webTorrent \(u) policy rejection names kind and scheme", reason) } else { check(false, "E2 webTorrent \(u) rejected by policy") }
}
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .webTorrent) == .reject(reason: "webTorrent source without a URL"), "E2 webTorrent without a URL rejected")
for u in ["ftp://127.0.0.1/x.mov", "file:///etc/hostname", "rtmp://127.0.0.1/x"] {
    epoch += 1
    let dw = FFmpegSoftwareDecoder()
    do {
        try await dw.open(source: SourceDescriptor(id: u, kind: .webTorrent, seekable: true), session: SessionID(uncheckedEpoch: epoch))
        check(false, "E3 adapter rejects webTorrent \(u)", "open succeeded")
    } catch let e as FFmpegSoftwareDecoder.OpenError {
        let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
        if case .rejected(let m) = e { check(m.contains("webTorrent scheme not admitted: \(named)"), "E3 adapter rejects webTorrent \(u) naming kind and scheme", m) }
        else { check(false, "E3 adapter rejects webTorrent \(u)", "\(e)") }
    } catch { check(false, "E3 adapter rejects webTorrent \(u)", "\(error)") }
}
epoch += 1
let dwt = FFmpegSoftwareDecoder()
var e4Admission = true
var e4Info = "open ok"
do {
    try await dwt.open(source: SourceDescriptor(id: httpURL, kind: .webTorrent, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    await dwt.close(session: SessionID(uncheckedEpoch: epoch))
} catch let e as FFmpegSoftwareDecoder.OpenError {
    e4Info = "\(e)"
    if case .rejected(let m) = e, m.contains("not admitted") || m.contains("local sources only") { e4Admission = false }
} catch { e4Info = "\(error)" }
check(e4Admission, "E4 webTorrent http URL passes admission and the open reaches the decoder (decode outcome out of scope)", e4Info)
print("INFO E4 open outcome after admission: \(e4Info)")
check(AdmissionTable.admittedSourceKinds == [.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg] && AdmissionTable.schemeGatedKinds == [.remote, .iptv, .webTorrent, .ytdl, .archiveOrg], "E5 admitted and scheme-gated kinds exact")

// ---- F-block (queue 34, d4 rung 6): ytdl source class (new SourceDescriptor.Kind.ytdl) behind the same http/https allowlist. Admission decision only; no ytdl resolution or network decode claim.
check(AdmissionTable.isAdmittedSource(kind: .ytdl), "F1 ytdl kind admitted by table")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .ytdl, sourceURL: "http://127.0.0.1:8901/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "F1 policy admits ytdl http")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .ytdl, sourceURL: "https://example.invalid/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "F1 policy admits ytdl https")
for u in ["ftp://127.0.0.1/x", "rtsp://127.0.0.1/x", "plain-id-no-scheme"] {
    let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
    let d = policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .ytdl, sourceURL: u)
    if case .reject(let reason) = d { check(reason.contains("ytdl scheme not admitted: \(named)"), "F2 ytdl \(u) policy rejection names kind and scheme", reason) } else { check(false, "F2 ytdl \(u) rejected by policy") }
}
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .ytdl) == .reject(reason: "ytdl source without a URL"), "F2 ytdl without a URL rejected")
epoch += 1
let dyf = FFmpegSoftwareDecoder()
do {
    try await dyf.open(source: SourceDescriptor(id: "ftp://127.0.0.1/x.mov", kind: .ytdl, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    check(false, "F3 adapter rejects ytdl ftp:// before any I/O", "open succeeded")
} catch let e as FFmpegSoftwareDecoder.OpenError {
    if case .rejected(let m) = e { check(m.contains("ytdl scheme not admitted: ftp"), "F3 adapter rejects ytdl ftp:// naming kind and scheme", m) } else { check(false, "F3 adapter rejects ytdl ftp://", "\(e)") }
} catch { check(false, "F3 adapter rejects ytdl ftp://", "\(error)") }
epoch += 1
let dyt = FFmpegSoftwareDecoder()
var f4Admission = true
var f4Info = "open ok"
do {
    try await dyt.open(source: SourceDescriptor(id: httpURL, kind: .ytdl, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    await dyt.close(session: SessionID(uncheckedEpoch: epoch))
} catch let e as FFmpegSoftwareDecoder.OpenError {
    f4Info = "\(e)"
    if case .rejected(let m) = e, m.contains("not admitted") || m.contains("local sources only") { f4Admission = false }
} catch { f4Info = "\(error)" }
check(f4Admission, "F4 ytdl http URL passes admission and the open reaches the decoder (decode outcome out of scope)", f4Info)
print("INFO F4 open outcome after admission: \(f4Info)")
check(AdmissionTable.admittedSourceKinds == [.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg] && AdmissionTable.schemeGatedKinds == [.remote, .iptv, .webTorrent, .ytdl, .archiveOrg] && AdmissionTable.admittedRemoteSchemes == ["http", "https"], "F5 admitted and scheme-gated kinds exact, allowlist unchanged")

// ---- G-block (queue 35, d4 rung 7, final): archiveOrg source class (new SourceDescriptor.Kind.archiveOrg) behind the same http/https allowlist. Admission decision only; no archive.org network or decode claim.
check(AdmissionTable.isAdmittedSource(kind: .archiveOrg), "G1 archiveOrg kind admitted by table")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .archiveOrg, sourceURL: "http://127.0.0.1:8901/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "G1 policy admits archiveOrg http")
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .archiveOrg, sourceURL: "https://example.invalid/a.mov") == .admit(container: mp4c, videoCodec: "h264"), "G1 policy admits archiveOrg https")
for u in ["ftp://127.0.0.1/x", "rtsp://127.0.0.1/x", "plain-id-no-scheme"] {
    let named = AdmissionTable.remoteScheme(of: u) ?? "(none)"
    let d = policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .archiveOrg, sourceURL: u)
    if case .reject(let reason) = d { check(reason.contains("archiveOrg scheme not admitted: \(named)"), "G2 archiveOrg \(u) policy rejection names kind and scheme", reason) } else { check(false, "G2 archiveOrg \(u) rejected by policy") }
}
check(policy.evaluate(containerName: mp4c, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .archiveOrg) == .reject(reason: "archiveOrg source without a URL"), "G2 archiveOrg without a URL rejected")
epoch += 1
let dag = FFmpegSoftwareDecoder()
do {
    try await dag.open(source: SourceDescriptor(id: "ftp://127.0.0.1/x.mov", kind: .archiveOrg, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    check(false, "G3 adapter rejects archiveOrg ftp:// before any I/O", "open succeeded")
} catch let e as FFmpegSoftwareDecoder.OpenError {
    if case .rejected(let m) = e { check(m.contains("archiveOrg scheme not admitted: ftp"), "G3 adapter rejects archiveOrg ftp:// naming kind and scheme", m) } else { check(false, "G3 adapter rejects archiveOrg ftp://", "\(e)") }
} catch { check(false, "G3 adapter rejects archiveOrg ftp://", "\(error)") }
epoch += 1
let dat = FFmpegSoftwareDecoder()
var g4Admission = true
var g4Info = "open ok"
do {
    try await dat.open(source: SourceDescriptor(id: httpURL, kind: .archiveOrg, seekable: true), session: SessionID(uncheckedEpoch: epoch))
    await dat.close(session: SessionID(uncheckedEpoch: epoch))
} catch let e as FFmpegSoftwareDecoder.OpenError {
    g4Info = "\(e)"
    if case .rejected(let m) = e, m.contains("not admitted") || m.contains("local sources only") { g4Admission = false }
} catch { g4Info = "\(error)" }
check(g4Admission, "G4 archiveOrg http URL passes admission and the open reaches the decoder (decode outcome out of scope)", g4Info)
print("INFO G4 open outcome after admission: \(g4Info)")
check(AdmissionTable.admittedSourceKinds == [.local, .remote, .iptv, .webTorrent, .ytdl, .archiveOrg] && AdmissionTable.schemeGatedKinds == [.remote, .iptv, .webTorrent, .ytdl, .archiveOrg] && AdmissionTable.admittedRemoteSchemes == ["http", "https"], "G5 admitted and scheme-gated kinds exact, allowlist unchanged (d4 ladder complete)")

// H: local open handle identity comes from the descriptor that is read, not from the path.
do {
    let dir = NSTemporaryDirectory() + "gorav-open-handle-\(getpid())-\(UInt32.random(in: 0...UInt32.max))"
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(atPath: dir) }
    let path = dir + "/a.bin", other = dir + "/b.bin"
    try Data("0123456789".utf8).write(to: URL(fileURLWithPath: path))
    try Data("abcdefghijklmnopqrstuvwxyz".utf8).write(to: URL(fileURLWithPath: other))
    var st = stat(); check(stat(path, &st) == 0, "H0 fixture stat")
    guard let h = LocalFileOpenHandle(path: path) else { fatalError("H1 open") }
    let id0 = h.identityAtOpen
    check(id0.inode == UInt64(st.st_ino) && id0.bytes == 10 && id0.mtimeNs > 0, "H1 identity equals fstat of the opened file")
    check(h.currentIdentity() == id0, "H1 current identity equals identity at open")
    var buf = [UInt8](repeating: 0, count: 4)
    check(buf.withUnsafeMutableBytes { h.read(into: $0.baseAddress!, count: 4) } == .bytes(4) && buf == Array("0123".utf8), "H2 reads from the start")
    check(h.seek(offset: 8, whence: SEEK_SET) == 8, "H2 seek set")
    check(buf.withUnsafeMutableBytes { h.read(into: $0.baseAddress!, count: 4) } == .bytes(2) && Array(buf[0..<2]) == Array("89".utf8), "H2 short read at end")
    check(buf.withUnsafeMutableBytes { h.read(into: $0.baseAddress!, count: 4) } == .endOfFile, "H2 end of file is distinct")
    check(h.seek(offset: -1, whence: SEEK_SET) == nil && h.seek(offset: 0, whence: 99) == nil, "H2 bad seek refused")
    // Replace the path with a different file: the handle keeps the original object.
    check(rename(other, path) == 0, "H3 replace path")
    check(h.currentIdentity() == id0, "H3 replaced path does not change the opened identity")
    check(h.seek(offset: 0, whence: SEEK_SET) == 0 && buf.withUnsafeMutableBytes { h.read(into: $0.baseAddress!, count: 4) } == .bytes(4) && buf == Array("0123".utf8), "H3 handle still reads the original bytes")
    guard let h2 = LocalFileOpenHandle(path: path) else { fatalError("H3 reopen") }
    check(h2.identityAtOpen.inode != id0.inode && h2.identityAtOpen.bytes == 26, "H3 a new open sees the replacement")
    // In-place modification of the opened object is visible on the same descriptor.
    let fh = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
    try fh.seekToEnd(); try fh.write(contentsOf: Data("more".utf8)); try fh.close()
    check(h2.currentIdentity() != h2.identityAtOpen && h2.currentIdentity()?.bytes == 30, "H4 in-place change differs from identity at open")
    h.close(); h.close()
    check(!h.isOpen && h.currentIdentity() == nil && buf.withUnsafeMutableBytes { h.read(into: $0.baseAddress!, count: 4) } == .failure(EBADF), "H5 closed handle has no identity and no reads")
    check(LocalFileOpenHandle(path: dir) == nil && LocalFileOpenHandle(path: dir + "/missing") == nil, "H6 directory and missing path are not opened")

    // H7-H10 extend the H block to the path the audio decoder actually takes: a name
    // opened relative to a directory descriptor (FFmpegSoftwareAudioDecoder:416), not a
    // path opened a second time. Fresh fixtures, so the H3/H4 mutations above do not
    // decide what these cases read.
    let dpath = dir + "/d.bin", epath = dir + "/e.bin"
    try Data("DESCRIPTOR".utf8).write(to: URL(fileURLWithPath: dpath))
    try Data("replacement-object".utf8).write(to: URL(fileURLWithPath: epath))
    let dirFD = open(dir, O_RDONLY | O_DIRECTORY)
    check(dirFD >= 0, "H7 directory descriptor opened")
    // H7 extends H1: the identity is read from the descriptor the reader reads through.
    guard let hd = LocalFileOpenHandle(directoryFD: dirFD, name: "d.bin") else { fatalError("H7 descriptor open") }
    let idd = hd.identityAtOpen
    var stD = stat(); check(stat(dpath, &stD) == 0, "H7 fixture stat for the descriptor open")
    check(idd.inode == UInt64(stD.st_ino) && idd.bytes == 10 && idd.mtimeNs > 0, "H7 identity equals fstat of the file the directory descriptor names")
    check(hd.currentIdentity() == idd, "H7 current identity equals identity at open")
    var dbuf = [UInt8](repeating: 0, count: 4)
    check(dbuf.withUnsafeMutableBytes { hd.read(into: $0.baseAddress!, count: 4) } == .bytes(4) && dbuf == Array("DESC".utf8), "H7 reads through the descriptor handle")
    // H8 extends H3: replacing the path does not change the object the handle reads.
    check(rename(epath, dpath) == 0, "H8 replace the path the descriptor named")
    check(hd.currentIdentity() == idd, "H8 replaced path does not change the descriptor identity")
    check(hd.seek(offset: 0, whence: SEEK_SET) == 0 && dbuf.withUnsafeMutableBytes { hd.read(into: $0.baseAddress!, count: 4) } == .bytes(4) && dbuf == Array("DESC".utf8), "H8 handle still reads the original object after the rename")
    // H9 extends H6: every refusal the descriptor initializer documents.
    check(LocalFileOpenHandle(directoryFD: -1, name: "d.bin") == nil, "H9 missing directory descriptor is not opened")
    check(LocalFileOpenHandle(directoryFD: dirFD, name: "") == nil, "H9 empty name is not opened")
    check(LocalFileOpenHandle(directoryFD: dirFD, name: dpath) == nil, "H9 absolute name is not opened")
    check(LocalFileOpenHandle(directoryFD: dirFD, name: ".") == nil, "H9 directory name is not opened")
    // H10 extends H5: the decoder closes the directory descriptor one line after the open
    // (:417); the handle keeps reading because it holds its own descriptor.
    check(close(dirFD) == 0, "H10 directory descriptor closed after the open")
    check(hd.seek(offset: 8, whence: SEEK_SET) == 8 && dbuf.withUnsafeMutableBytes { hd.read(into: $0.baseAddress!, count: 4) } == .bytes(2) && Array(dbuf[0..<2]) == Array("OR".utf8), "H10 handle still reads after the directory descriptor is closed")
    hd.close(); hd.close()
    check(!hd.isOpen && hd.currentIdentity() == nil && dbuf.withUnsafeMutableBytes { hd.read(into: $0.baseAddress!, count: 4) } == .failure(EBADF), "H10 closed handle has no identity and no reads")
} catch { check(false, "H handle test setup", "\(error)") }

// ---- T-block (G-060b tap): the subtitle packet tap does not change video or audio
// admission. Same fixture, one run with the tap installed and one without; the
// video frame count, the audio pcm frame count and the end-of-stream reach must
// match, and the tapped run must actually have seen subtitle packets.
let tapFixture = "\(cwd)/fixtures/sub-tap-e1-h264-aac-10s.mkv"
let tapRoot = "\(cwd)/fixtures"

func drainVideoTap(path: String, root: String, tap: Bool, epoch: UInt64) async
    -> (frames: Int, eos: Bool, subtitlePackets: Int, failed: String?) {
    var frames = 0
    var eos = false
    // The sink runs on the decoder's own thread while this function reads the count, so the
    // tally needs one owner both sides can share. AtomicU64 is the codebase's checked atomic
    // (GorAVPlaybackCore/SPSC.swift); the captured var was the data race the compiler reports.
    let subtitlePackets = AtomicU64(0)!
    let d = FFmpegSoftwareDecoder()
    if tap {
        d.subtitlePacketSink = { _, _, _, _ in subtitlePackets.fetchAdd(1) }
    }
    do {
        try d.pinLocalRoots([root])
        try await d.open(source: SourceDescriptor(id: path, kind: .local, seekable: true),
                         session: SessionID(uncheckedEpoch: epoch))
        var guardCount = 0
        while guardCount < 20_000 {
            guardCount += 1
            guard let event = await d.nextEvent(session: SessionID(uncheckedEpoch: epoch)) else { break }
            switch event {
            case .frameDecoded: frames += 1
            case .endOfStream: eos = true
            case .failed(let code, let summary): return (frames, eos, Int(subtitlePackets.load()), "\(code) \(summary)")
            case .opened, .interrupted, .feedSaturated: continue
            }
            if eos { break }
        }
        await d.close(session: SessionID(uncheckedEpoch: epoch))
    } catch {
        return (frames, eos, Int(subtitlePackets.load()), "\(error)")
    }
    return (frames, eos, Int(subtitlePackets.load()), nil)
}

func drainAudioFrames(path: String, root: String, epoch: UInt64) async -> (frames: Int, failed: String?) {
    var frames = 0
    let a = FFmpegSoftwareAudioDecoder()
    do {
        try a.pinLocalRoots([root])
        try await a.open(source: SourceDescriptor(id: path, kind: .local, seekable: true),
                         session: SessionID(uncheckedEpoch: epoch))
        var guardCount = 0
        while guardCount < 20_000 {
            guardCount += 1
            guard let event = await a.nextEvent(session: SessionID(uncheckedEpoch: epoch)) else { break }
            switch event {
            case .pcm: frames += 1
            case .endOfStream: return (frames, nil)
            case .failed(let code, let summary): return (frames, "\(code) \(summary)")
            case .opened: continue
            }
        }
        await a.close(session: SessionID(uncheckedEpoch: epoch))
    } catch {
        return (frames, "\(error)")
    }
    return (frames, nil)
}

// The tap rows need the h264 decoder inside the built binary. Without it both runs
// fail for a reason that has nothing to do with the tap, so the rows are named as
// not run and the run still exits non-zero: a silent skip would hide a real drop.
let hasH264Decoder = gorav_l3_has_decoder("h264") == 1
if !hasH264Decoder {
    print("ENV: no h264 decoder, T1-T5 not run")
    envSkips += 1
} else if FileManager.default.fileExists(atPath: tapFixture) {
    let off = await drainVideoTap(path: tapFixture, root: tapRoot, tap: false, epoch: 401)
    let on = await drainVideoTap(path: tapFixture, root: tapRoot, tap: true, epoch: 402)
    check(off.failed == nil && on.failed == nil, "T1 both tap runs decode without failure", "\(String(describing: off.failed)) \(String(describing: on.failed))")
    check(off.frames > 0 && on.frames == off.frames, "T2 video frame count is the same with and without the subtitle tap", "off=\(off.frames) on=\(on.frames)")
    check(off.eos && on.eos, "T3 both runs reach end of stream")
    check(on.subtitlePackets > 0 && off.subtitlePackets == 0, "T4 the tap sees subtitle packets only when it is installed", "off=\(off.subtitlePackets) on=\(on.subtitlePackets)")
    let audioA = await drainAudioFrames(path: tapFixture, root: tapRoot, epoch: 403)
    let audioB = await drainAudioFrames(path: tapFixture, root: tapRoot, epoch: 404)
    check(audioA.failed == nil && audioB.failed == nil && audioA.frames > 0 && audioA.frames == audioB.frames,
          "T5 audio pcm frame count is the same across runs", "a=\(audioA.frames) b=\(audioB.frames)")
} else {
    check(false, "T0 subtitle tap fixture present", tapFixture)
}

// A5: AA 103 item 7 audio stream selection (2026-12-20). One rule decides both
// the stream the gate judges and the stream the leg opens. Pure logic, no media.
func cand(_ index: Int32, _ codec: String, _ hasDecoder: Bool = true) -> AdmissionTable.AudioStreamCandidate {
    AdmissionTable.AudioStreamCandidate(index: index, codec: codec, hasDecoder: hasDecoder)
}
let pcm24ThenAac = [cand(0, "pcm_s24le"), cand(1, "aac")]
let autoFallback = AdmissionTable.chooseAudioStream(candidates: pcm24ThenAac, selectedIndex: 0, explicitSelection: false)
check(autoFallback.index == 1 && autoFallback.codec == "aac", "A5a automatic selection falls back to the admitted stream")
check(autoFallback.fallbackNote?.contains("stream 0") == true
      && autoFallback.fallbackNote?.contains("pcm_s24le") == true
      && autoFallback.fallbackNote?.contains("stream 1") == true,
      "A5b the fallback names the dropped stream, its codec and the replacement")
let allOutside = [cand(0, "pcm_s24le"), cand(1, "pcm_s24le")]
let noneAdmitted = AdmissionTable.chooseAudioStream(candidates: allOutside, selectedIndex: 0, explicitSelection: false)
check(noneAdmitted.index == 0 && noneAdmitted.codec == "pcm_s24le" && noneAdmitted.fallbackNote == nil,
      "A5c nothing admitted leaves the selected stream for the gate's typed refusal")
let explicitChoice = AdmissionTable.chooseAudioStream(candidates: pcm24ThenAac, selectedIndex: 0, explicitSelection: true)
check(explicitChoice.index == 0 && explicitChoice.codec == "pcm_s24le" && explicitChoice.fallbackNote == nil,
      "A5d an explicit choice never falls back")
let noDecoderForAac = [cand(0, "pcm_s24le"), cand(1, "aac", false)]
let decoderGap = AdmissionTable.chooseAudioStream(candidates: noDecoderForAac, selectedIndex: 0, explicitSelection: false)
check(decoderGap.index == 0 && decoderGap.fallbackNote == nil,
      "A5e an admitted codec with no decoder is not a fallback target")
let selectedAdmitted = AdmissionTable.chooseAudioStream(candidates: pcm24ThenAac, selectedIndex: 1, explicitSelection: false)
check(selectedAdmitted.index == 1 && selectedAdmitted.fallbackNote == nil, "A5f an admitted selection is left alone")

if envSkips > 0 { print("ADMISSION TESTS NOT RUN: \(envSkips) environment skip") }
print(failures == 0 ? "ALL ADMISSION TESTS PASS" : "ADMISSION TEST FAILURES: \(failures)")
Foundation.exit(failures == 0 && envSkips == 0 ? 0 : 1)
