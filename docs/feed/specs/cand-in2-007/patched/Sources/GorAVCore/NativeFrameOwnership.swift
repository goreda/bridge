import Foundation

/// The decoder/demux record gate for the immutable ORIGINAL-PTS carry (R9): the frame owner's AVFrame pts
/// ticks + stream time_base are carried EXACTLY as recorded. num != 1 or den <= 0 is DECLINED (nil) instead
/// of rescaled into a different rational, and a missing pts record is nil - the export provenance then
/// refuses typed (.provenanceUnrecorded) instead of reconstructing from a seconds Double.
public struct RecordedPTS: Equatable, Sendable {
    /// The original pts ticks in the source stream timebase.
    public let num: Int64
    /// The recorded time_base.den; a tick is 1/den seconds (time_base.num == 1 required).
    public let den: Int64
    public init?(ticks: Int64?, timeBaseNum: Int64, timeBaseDen: Int64) {
        guard let t = ticks, timeBaseNum == 1, timeBaseDen > 0 else { return nil }
        num = t; den = timeBaseDen
    }
}

/// Native frame origin is captured at producer admission, never reconstructed
/// from the consumer's current generation after an await.
public struct NativeFrameProvenance: Equatable, Sendable {
    public let source: SourceSession
    public let ptsSeconds: Double
    public let durationSeconds: Double
    /// The frame owner's recorded ORIGINAL pts ticks and source timebase denominator (time_base.den with
    /// num == 1), captured at decode - never reconstructed from ptsSeconds. nil = not recorded.
    public let originalPtsNum: Int64?
    public let originalPtsDen: Int64?
    public init(source: SourceSession, ptsSeconds: Double, durationSeconds: Double,
                originalPtsNum: Int64? = nil, originalPtsDen: Int64? = nil) {
        self.source = source; self.ptsSeconds = ptsSeconds; self.durationSeconds = durationSeconds
        self.originalPtsNum = originalPtsNum; self.originalPtsDen = originalPtsDen
    }
    public func admits(source expected: SourceSession, ptsSeconds pts: Double, durationSeconds duration: Double) -> Bool {
        source.session != 0 && source == expected && pts.isFinite && duration.isFinite && duration > 0
            && ptsSeconds.isFinite && durationSeconds.isFinite && durationSeconds > 0
            && ptsSeconds == pts && durationSeconds == duration
    }
}

/// Shared read-only native ownership. Darwin stores a CVPixelBuffer here;
/// portable tests use a deinit-counted object. The final owner releases it
/// exactly once. No explicit release may invalidate another GPU/slot reader.
public final class NativeFrameOwnership: @unchecked Sendable {
    private let retainedObject: AnyObject
    public let provenance: NativeFrameProvenance
    public init(retaining object: AnyObject, provenance: NativeFrameProvenance) {
        retainedObject = object; self.provenance = provenance
    }
}

/// A small recycle seam shared by renderer slots and the portable lifetime
/// test. The renderer's lock guards mutation. A GPU callback keeps its own
/// strong reference, so recycling a slot cannot release an in-flight image.
public struct NativeFrameSlot {
    public private(set) var ownership: NativeFrameOwnership?
    public init() {}
    public mutating func replace(with ownership: NativeFrameOwnership?) { self.ownership = ownership }
    public mutating func recycle() { ownership = nil }
}

public enum NativeFrameProducerError: Error, Equatable, Sendable {
    case staleSession
    case staleGeneration
    case missingFrame
    case unsupportedFormat
    case hardwareFailure(Int)
}

#if canImport(CoreVideo)
/// Decoder integration contract. The mixed decoder implementation is not
/// part of this patch. nil means the admitted frame is software, not EOS.
/// Throwing a hardware error must enter the bounded fresh software reopen.
public protocol NativeVideoFrameProducer: Sendable {
    /// Execute under the decoder's frame-table owner. Verify handle, real
    /// session, original frame generation and PTS before retaining the
    /// CVPixelBuffer from the hardware AVFrame. Never relabel an old frame
    /// with the caller's current generation. The returned payload owns its
    /// native reference after AVFrame release, until all slot/GPU owners drop.
    func retainNativeFrame(handle: UInt64, provenance: NativeFrameProvenance) async throws -> VTFramePayload?
}
#endif


