// Demuxer admission vector table (card 2026-12-19): every reachable branch of DemuxerPolicy.evaluate, driven with
// values only - no libav, no ffmpeg, no media file, no network.
//
// The pinned source is Sources/GorAVNativeProbeKit/DemuxerPolicy.swift (blob 9ea637fb, 92 lines); the line numbers
// below are its guard lines and are printed so a reader can check the row against the source. Every expected string
// is the text that guard renders, character for character.
//
// Branch :39 ("source kind not admitted") is NOT driven: AdmissionTable.admittedSourceKinds (AdmissionTable.swift:48)
// admits all six cases that Boundary.swift:54 declares for SourceDescriptor.Kind, so no value can reach that guard.
// It is reported as UNREACHABLE and the product is not changed to reach it.
//
// Rows :70 and :81 are two branches with ONE string (audioStreamCount == 1 and > 1), which is why both are here: a
// count of distinct strings would say eight where the source has nine branches.
import Foundation
import GorAVCore
import GorAVNativeProbeKit

let mov = "mov,mp4,m4a,3gp,3g2,mj2"

func text(_ d: DemuxerPolicy.Decision) -> String {
    switch d {
    case .admit(let container, let codec): return "admit(container: \(container), videoCodec: \(codec))"
    case .reject(let reason): return "reject(reason: \"\(reason)\")"
    }
}

struct Vector {
    let line: String          // the guard line in DemuxerPolicy.swift this vector reaches
    let branch: String        // what that branch is
    let input: String         // the exact values passed, for the reader
    let want: DemuxerPolicy.Decision
    let run: () -> DemuxerPolicy.Decision
}

let policy = DemuxerPolicy()

let vectors: [Vector] = [
    Vector(line: ":43", branch: "scheme-gated kind without a URL", input: "kind=.remote url=nil container=\(mov) video=h264 v=1 a=0",
           want: .reject(reason: "remote source without a URL"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .remote, sourceURL: nil) }),

    Vector(line: ":45", branch: "scheme-gated kind with a non-admitted scheme", input: "kind=.remote url=ftp://host/a.mov container=\(mov) video=h264 v=1 a=0",
           want: .reject(reason: "remote scheme not admitted: ftp"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0, sourceKind: .remote, sourceURL: "ftp://host/a.mov") }),

    Vector(line: ":49", branch: "container outside the probe set", input: "kind=nil container=avi video=h264 v=1 a=0",
           want: .reject(reason: "container not admitted: avi"),
           run: { policy.evaluate(containerName: "avi", videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) }),

    Vector(line: ":56", branch: "unknown stream types present", input: "container=\(mov) video=h264 v=1 a=1(aac) other=1 subtitles=2",
           want: .reject(reason: "unsupported stream types rejected before first decode read (other=1, subtitles=2)"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 1, subtitleStreamCount: 2, audioCodecName: "aac") }),

    Vector(line: ":70", branch: "one audio stream outside the admitted audio set", input: "container=\(mov) video=h264 v=1 a=1(vorbis)",
           want: .reject(reason: "mixed-media audio profile not admitted (container=\(mov) audioCodec=vorbis)"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "vorbis") }),

    Vector(line: ":81", branch: "several audio streams, the selected one outside the admitted set (same string as :70)", input: "container=\(mov) video=h264 v=1 a=2(vorbis)",
           want: .reject(reason: "mixed-media audio profile not admitted (container=\(mov) audioCodec=vorbis)"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 2, otherStreamCount: 0, audioCodecName: "vorbis") }),

    Vector(line: ":85", branch: "video stream count is not one", input: "container=\(mov) video=h264 v=2 a=0",
           want: .reject(reason: "expected exactly one video stream, found 2"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 2, audioStreamCount: 0, otherStreamCount: 0) }),

    Vector(line: ":88", branch: "video codec outside the admitted set", input: "container=\(mov) video=mpeg2video v=1 a=0",
           want: .reject(reason: "video codec not admitted: mpeg2video"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "mpeg2video", videoStreamCount: 1, audioStreamCount: 0, otherStreamCount: 0) }),

    Vector(line: ":90", branch: "admitted control", input: "container=\(mov) video=h264 v=1 a=1(aac)",
           want: .admit(container: mov, videoCodec: "h264"),
           run: { policy.evaluate(containerName: mov, videoCodecName: "h264", videoStreamCount: 1, audioStreamCount: 1, otherStreamCount: 0, audioCodecName: "aac") }),
]

var pass = 0
var fail = 0

print("ADMISSION vectors: DemuxerPolicy.evaluate, values only (no libav, no ffmpeg, no media, no network)")
for v in vectors {
    let got = v.run()
    let ok = got == v.want
    if ok { pass += 1 } else { fail += 1 }
    print("ADMISSION row=\(v.line) \(ok ? "PASS" : "FAIL") branch=\(v.branch)")
    print("ADMISSION   input=\(v.input)")
    print("ADMISSION   rule=\(text(v.want))")
    if !ok { print("ADMISSION   GOT =\(text(got))") }
}

// The two same-string branches, stated once: if either row above ever drifts, this line shows why the count is nine.
print("ADMISSION same-string rows :70 and :81 render one rule text; they differ only in audioStreamCount (1 vs 2)")

// :39, reported and not driven. Both citations are printed so the claim is checkable against the tree.
print("ADMISSION unreachable=:39 rule=\"source kind not admitted\" reason=all six kinds admitted "
      + "(AdmissionTable.swift:48 admittedSourceKinds == Boundary.swift:54 SourceDescriptor.Kind cases)")

// pass counts the nine reachable rows: eight refusals and one admitted control. fail counts rows whose decision
// differed. unreachable counts the one branch reported above, which no value can drive.
print("ADMISSION pass=\(pass) fail=\(fail) unreachable=1 rows=\(vectors.count) refusals=8 admit=1")

exit(fail == 0 ? 0 : 1)
