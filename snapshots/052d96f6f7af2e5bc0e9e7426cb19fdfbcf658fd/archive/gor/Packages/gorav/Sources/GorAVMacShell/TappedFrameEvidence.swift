#if canImport(AppKit) && canImport(CoreVideo)
import CoreVideo
import Foundation
import GorAVNativeProbeKit
import GorAVPlaybackCore

// R9 (all-source crop): the Darwin producer and caller that map an already-retained tapped frame
// to CropFrameEvidence and into the gate. It reads the frame the pump already retained; it never
// asks the decoder for a frame and never seeks, so no A/V position changes because of a crop
// decision, and no second apply path exists here.
//
// Bounded twice: the gate answers isPollDue before the plane is copied, so a caller polling at
// frame rate copies at the gate's interval; and one poll copies exactly one plane.

public enum TappedFrameEvidence {
    public static func evidence(of frame: TappedFrame,
                               videoStreamIndex: Int32? = nil) -> CropFrameEvidence? {
        guard let plane = TappedFrameLuma.lumaPlane(of: frame) else { return nil }
        let native = NativeFrame(session: frame.session, handle: frame.handle, pts: frame.pts,
                                 duration: 0, width: frame.width, height: frame.height,
                                 pixelFormatName: frame.pixelFormatName, isKeyFrame: false)
        return CropFrameEvidence(frame: native, seekGeneration: frame.seekGeneration,
                                 source: frame.source, videoStreamIndex: videoStreamIndex,
                                 plane: plane)
    }
}

/// The caller: poll at any cadence, copy only when a poll is due, fence every frame against the
/// owner's authoritative identity, and hand the completed suggestion to the shared acceptance path.
public struct TappedFrameCropFeed {
    public private(set) var gate: CropEvidenceGate
    private let videoStreamIndex: Int32?

    public init?(minInterval: Double, requiredAgreement: Int, videoStreamIndex: Int32?) {
        guard let gate = CropEvidenceGate(minInterval: minInterval,
                                          requiredAgreement: requiredAgreement) else { return nil }
        self.gate = gate
        self.videoStreamIndex = videoStreamIndex
    }

    /// `tap` returns the session's newest retained frame, or nil when none is wired or the newest
    /// frame is stale. Called only when a poll is due, so a frame-rate caller never copies at frame
    /// rate. `authoritative` returns the identity of the load the owner currently has open; it must
    /// come from the owner's own open state, never from the frame being polled.
    public mutating func poll(clock: Double, tap: () -> TappedFrame?,
                              authoritative: () -> CropFrameEvidence.Identity?)
        -> (evidence: CropFrameEvidence, suggestion: CropSuggestion)? {
        guard gate.isPollDue(clock: clock) else { return nil }
        let current = authoritative()
        guard let frame = tap() else { return nil }
        guard let evidence = TappedFrameEvidence.evidence(of: frame,
                                                          videoStreamIndex: videoStreamIndex) else { return nil }
        return gate.accept(clock: clock, evidence: evidence, authoritative: current)
    }
}
#endif
