// Two calls through DemuxerPolicy.evaluate, so a build also links and runs the type.
// Delete Sources/demuxer-policy-check and the last target if the card wants the library only.
import GorAVCore
import GorAVNativeProbeKit

let policy = DemuxerPolicy()

// The owner shape: one admitted video stream plus one admitted audio stream in the mov family.
let oneAudio = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2",
                               videoCodecName: "h264",
                               videoStreamCount: 1,
                               audioStreamCount: 1,
                               otherStreamCount: 0,
                               audioCodecName: "aac")
print("one-audio: \(oneAudio)")

// The multi-audio branch: two audio streams, the first one admitted. The policy admits on the
// codec of the selected (first) stream, not on the stream count.
let twoAudio = policy.evaluate(containerName: "mov,mp4,m4a,3gp,3g2,mj2",
                               videoCodecName: "h264",
                               videoStreamCount: 1,
                               audioStreamCount: 2,
                               otherStreamCount: 0,
                               audioCodecName: "ac3")
print("two-audio: \(twoAudio)")

// The refusal the HUD line names: an audio codec outside the admitted set.
let refusedAudio = policy.evaluate(containerName: "matroska,webm",
                                   videoCodecName: "h264",
                                   videoStreamCount: 1,
                                   audioStreamCount: 1,
                                   otherStreamCount: 0,
                                   audioCodecName: "pcm_s24le")
print("refused-audio: \(refusedAudio)")
