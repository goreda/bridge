import Foundation
import Dispatch
import GorAVCore
import GorAVFFmpegAdapter

// Headless A/V measurement through the production decoders, for one file.
//
// WHAT IT MEASURES: the media time each decoder reports for the same source, paired on one
// timeline - every video frame's pts against the audio buffers' firstSample. A slip shows up
// as a start gap, an end gap, or drift between them, and the pairing residual shows how far
// a frame sits from the nearest audio buffer start (bounded by half a buffer, granularity).
//
// WHAT IT DOES NOT MEASURE: the presentation clock - the audio device's render position
// against the display's swap time. That needs paired physical playback, and it is exactly
// why gorav-probe prints av_offset_s=NA ("A/V offset stays unavailable until paired physical
// playback is measured"). No receipt may read this probe as a presentation-sync proof.
@main struct AVSyncProbe {
    enum ProbeFailure: Error { case failed(String) }

    static func fail(_ message: String, _ code: Int32) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(code)
    }

    static func seconds(_ r: RationalTime?) -> Double? {
        guard let r, r.timescale != 0 else { return nil }
        let v = Double(r.value) / Double(r.timescale)
        return v.isFinite ? v : nil
    }

    static func main() async {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let path = args.first else { fail("usage: avsync-probe <file>", 65) }
        let url = URL(fileURLWithPath: path).resolvingSymlinksInPath().standardizedFileURL
        let root = url.deletingLastPathComponent().path
        let authority = PlaybackIdentityAuthority.shared

        // video leg
        guard let vsession = authority.issue() else { fail("identityExhausted", 70) }
        let vdec = FFmpegSoftwareDecoder()
        do { try vdec.pinLocalRoots([root]) } catch { fail("video pin: \(error)", 70) }
        do {
            try await vdec.open(source: SourceDescriptor(id: url.path, kind: .local, seekable: true),
                                session: vsession)
        } catch { fail("video open: \(error)", 70) }

        var vpts: [Double] = []
        var vframeDuration = 0.0
        var vended = false
        while !vended {
            guard let event = await vdec.nextEvent(session: vsession) else { break }
            switch event {
            case .frameDecoded(let frame):
                if case .success(let obs) = await vdec.observeRetainedFrame(handle: frame.handle, session: vsession),
                   let pts = obs.pts, obs.ptsTimeBaseNum > 0, obs.ptsTimeBaseDen > 0 {
                    let scale = Double(obs.ptsTimeBaseNum) / Double(obs.ptsTimeBaseDen)
                    let t = Double(pts) * scale
                    if t.isFinite {
                        vpts.append(t)
                        vframeDuration = max(vframeDuration, Double(max(0, obs.duration)) * scale)
                    }
                }
                await vdec.releaseFrame(handle: frame.handle, session: vsession)
            case .endOfStream: vended = true
            case .failed(let code, let summary): fail("video decode \(code): \(summary)", 70)
            case .interrupted: fail("video interrupted", 70)
            case .feedSaturated(let n): fail("video feedSaturated \(n)", 70)
            case .opened: break
            }
        }
        _ = await vdec.closeAndReport(session: vsession)

        // audio leg
        guard let asession = authority.issue() else { fail("identityExhausted", 70) }
        let adec = FFmpegSoftwareAudioDecoder()
        do { try adec.pinLocalRoots([root]) } catch { fail("audio pin: \(error)", 70) }
        do {
            try await adec.open(source: SourceDescriptor(id: url.path, kind: .local, seekable: true),
                                session: asession)
        } catch { fail("audio open: \(error)", 70) }
        guard let binding = adec.preparedShotBinding(session: asession) else {
            fail("audio binding unavailable", 70)
        }

        var apts: [Double] = []
        var abufferDuration = 0.0
        var aended = false
        while !aended {
            guard let envelope = await adec.nextBoundEvent(binding: binding) else { break }
            switch envelope.event {
            case .pcm(let frame):
                if let t = seconds(envelope.timing?.firstSample) {
                    apts.append(t)
                    if frame.sampleRate > 0 {
                        abufferDuration = max(abufferDuration, Double(frame.samples) / Double(frame.sampleRate))
                    }
                }
            case .endOfStream: aended = true
            case .failed(let code, let summary): fail("audio decode \(code): \(summary)", 70)
            case .opened: break
            }
        }
        await adec.close(session: asession)

        guard !vpts.isEmpty else { fail("no video frames", 70) }
        guard !apts.isEmpty else { fail("no audio buffers", 70) }

        let vFirst = vpts.min()!, vLastEnd = vpts.max()! + vframeDuration
        let aFirst = apts.min()!, aLastEnd = apts.max()! + abufferDuration
        let startGap = (aFirst - vFirst) * 1000.0
        let endGap = (aLastEnd - vLastEnd) * 1000.0
        let drift = endGap - startGap
        var worstPair = 0.0
        for t in vpts {
            let nearest = apts.min(by: { abs($0 - t) < abs($1 - t) }) ?? aFirst
            worstPair = max(worstPair, abs(nearest - t))
        }
        print(String(format: "av_sync: scope=decode-media-time frames=%d audio_buffers=%d start_gap_ms=%.3f end_gap_ms=%.3f drift_ms=%.3f pair_residual_ms_max=%.3f video_span_s=%.3f audio_span_s=%.3f frame_duration_ms=%.3f audio_buffer_ms=%.3f",
                     vpts.count, apts.count, startGap, endGap, drift, worstPair * 1000.0,
                     vLastEnd - vFirst, aLastEnd - aFirst, vframeDuration * 1000.0, abufferDuration * 1000.0))
    }
}
