// Presented frame size: what the host publishes, and the honest absence beside it.
// Rows: OBS-F01, OBS-F02.
//
// HostTransform.swift already carries the presented frame's width and height on
// EffectiveVideoGeometry (:57-58), but only as two Ints that exist because a
// geometry exists. A host that asks "how big is the frame as rendered" before
// the first presented frame, or on an audio-only source, has no answer and
// today has no value that says so - the honest answer is an absence with a
// reason, never a number nobody published and never the coded size standing in
// for the display size.
//
// The session publishes the same thing as one optional:
// GorAVEmbeddedSession.swift:174-175 documents `effectiveVideo` as "nil before
// the first presented frame" - one nil covering three different situations
// (not yet, never on this source, unusable values), with only the first
// documented. This file gives the absence its reason.
//
// The module also has LabMusicEngineMode.audioOnly (LabMusicMode.swift:19-21),
// a presentation mode derived from the track inventory. That is a different
// fact from "this source has no video track at all", so the absence below is
// its own case and that enum is neither reused nor edited.
//
// Pure values only: no Metal, no AppKit, no I/O, no mutation of HostTransform.
import Foundation

/// The presented frame's pixel size, as rendered. Cannot be constructed with a
/// non-positive dimension: an unusable size is an absence, not a size of zero.
public struct PresentedFrameSize: Equatable, Sendable {
    public let width: Int
    public let height: Int

    /// nil when either dimension is not positive.
    public init?(width: Int, height: Int) {
        guard width > 0, height > 0 else { return nil }
        self.width = width
        self.height = height
    }
}

/// Why there is no presented frame size. Each case names its own reason so a
/// caller can tell "not yet" from "never on this source" from "the values were
/// unusable", which one shared nil cannot.
public enum PresentedFrameSizeAbsence: Error, Equatable, Sendable, CustomStringConvertible {
    /// No frame has been presented yet: the answer is not known, not zero.
    case beforeFirstPresentedFrame
    /// The source carries no video track, so no presented frame size exists for
    /// its whole lifetime. The coded size must not be substituted.
    case audioOnlySource
    /// A frame was presented but its reported dimensions are not usable.
    case degenerateFrameSize(width: Int, height: Int)

    public var description: String {
        switch self {
        case .beforeFirstPresentedFrame:
            return "no presented frame yet"
        case .audioOnlySource:
            return "audio-only source: no presented frame size exists"
        case .degenerateFrameSize(let width, let height):
            return "presented frame size is not usable: \(width)x\(height)"
        }
    }
}

/// The published answer: a size, or the reason there is none.
public enum PresentedFrameSizeReport: Equatable, Sendable {
    case present(PresentedFrameSize)
    case absent(PresentedFrameSizeAbsence)

    /// The size, or nil when the report is an absence.
    public var size: PresentedFrameSize? {
        if case .present(let size) = self { return size }
        return nil
    }

    /// The reason, or nil when a size was published.
    public var absence: PresentedFrameSizeAbsence? {
        if case .absent(let absence) = self { return absence }
        return nil
    }
}

/// Decides the report. Audio-only wins over every other input, because such a
/// source never presents a frame: a stale hasPresentedFrame flag cannot turn it
/// into a size. After that, no presented frame is "not yet", and only then are
/// the dimensions judged.
public func presentedFrameSizeReport(hasVideoTrack: Bool,
                                     hasPresentedFrame: Bool,
                                     frameWidth: Int,
                                     frameHeight: Int) -> PresentedFrameSizeReport {
    guard hasVideoTrack else { return .absent(.audioOnlySource) }
    guard hasPresentedFrame else { return .absent(.beforeFirstPresentedFrame) }
    guard let size = PresentedFrameSize(width: frameWidth, height: frameHeight) else {
        return .absent(.degenerateFrameSize(width: frameWidth, height: frameHeight))
    }
    return .present(size)
}

/// The report for a geometry the module already computed. A geometry only
/// exists when its frame dimensions were positive, so this is always a size;
/// the drawable dimensions are deliberately not consulted.
public func presentedFrameSizeReport(from geometry: EffectiveVideoGeometry) -> PresentedFrameSizeReport {
    presentedFrameSizeReport(hasVideoTrack: true,
                             hasPresentedFrame: true,
                             frameWidth: geometry.frameWidth,
                             frameHeight: geometry.frameHeight)
}
