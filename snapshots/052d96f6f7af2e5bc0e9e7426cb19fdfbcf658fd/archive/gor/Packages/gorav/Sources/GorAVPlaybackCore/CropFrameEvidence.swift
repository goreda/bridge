import Foundation
import GorAVNativeProbeKit

// R9 (all-source crop): the decoded evidence one crop decision is allowed to rest on.
// Metadata alone is not evidence (a NativeFrame carries no pixels), and pixels alone are not
// evidence either (a plane from the previous source would otherwise be applied to the next one).
// This type pairs them and carries the identity that says which open they belong to.
//
// Identity is four fields, not two. A session epoch plus a seek generation does NOT survive a
// prepared source replacement: the replacement keeps the same session and can keep the same
// generation, so the provider-minted SourceToken is the only field that tells a pre-swap frame
// from a post-swap one. The video stream index is stamped by the producer because a retained
// frame carries no track id, and an unknown track never matches a known one.
//
// Nothing here seeks, decodes, or touches audio: the plane is the caller's copy of an already
// retained frame, and every identity field is the retained frame's own except the stream index.

public struct CropFrameEvidence: Sendable {
    public struct Identity: Equatable, Sendable {
        public let session: UInt64
        public let seekGeneration: UInt64
        /// nil on the legacy unfenced path; a nil token never matches a minted one.
        public let source: SourceToken?
        public let videoStreamIndex: Int32?
        public init(session: UInt64, seekGeneration: UInt64, source: SourceToken?,
                    videoStreamIndex: Int32?) {
            self.session = session; self.seekGeneration = seekGeneration
            self.source = source; self.videoStreamIndex = videoStreamIndex
        }
    }

    /// The frame the plane was taken from: session, handle, pts, geometry, format name.
    public let frame: NativeFrame
    public let seekGeneration: UInt64
    public let source: SourceToken?
    public let videoStreamIndex: Int32?
    public let plane: LumaPlane

    /// nil when the plane's geometry disagrees with the frame's: two numbers that do not
    /// describe the same picture are not evidence.
    public init?(frame: NativeFrame, seekGeneration: UInt64, source: SourceToken?,
                 videoStreamIndex: Int32?, plane: LumaPlane) {
        guard frame.width == plane.width, frame.height == plane.height else { return nil }
        self.frame = frame
        self.seekGeneration = seekGeneration
        self.source = source
        self.videoStreamIndex = videoStreamIndex
        self.plane = plane
    }

    public var identity: Identity {
        Identity(session: frame.session, seekGeneration: seekGeneration,
                 source: source, videoStreamIndex: videoStreamIndex)
    }
}

/// A CropDetecting that answers only for the frame its evidence belongs to.
///
/// `CropDetecting.suggest(frame:)` hands the detector a frame and nothing else, so a detector
/// holding a plane must prove the plane is that frame's. Session and frame handle are the proof:
/// a new open or a new decoded frame changes at least one of them. A mismatch returns nil, which
/// the crop controller already reads as "no suggestion", never as "no bars".
public struct EvidenceCropDetector: CropDetecting {
    public let evidence: CropFrameEvidence
    public let config: BorderScanConfig

    public init(evidence: CropFrameEvidence, config: BorderScanConfig = BorderScanConfig()) {
        self.evidence = evidence
        self.config = config
    }

    public func suggest(frame: NativeFrame) -> CropSuggestion? {
        guard frame.session == evidence.frame.session,
              frame.handle == evidence.frame.handle else { return nil }
        return TapCropDetector.detect(evidence.plane, config: config)
    }
}
