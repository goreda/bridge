// Stereo admission: a non-match says which field failed.
// Rows: OBS-F01, OBS-F02.
//
// StereoLookStageSource.swift's matches() (:101-106) collapses seven conditions
// into one Bool:
//
//     self.session == session && self.source == source &&
//     self.sourceGeneration == sourceGeneration && self.acceptanceEpoch == acceptanceEpoch &&
//     selectedVideoIndex >= 0 && uncroppedWidth > 0 && uncroppedHeight > 0
//
// The consumer is the stage pull path (StereoLookStageAdapter holds a
// StereoLookStageSource): when a pulled host input stops matching, the stage
// keeps the previous admission or drops the look, and nothing can say which of
// the seven conditions stopped holding - a wrong session, a stale generation
// and an unusable width all read as the same "no".
//
// This file does not change the rule. It reports it field by field, in the same
// order as the expression above, so `verdict.matched` is true exactly when
// matches() is true.
//
// The verdict takes a plain StereoAdmissionSnapshot rather than the admission
// itself, because the admission's initialiser is @_spi(NativeStereoAdmission)
// and its type sits in a file whose transitive closure needs modules this
// export does not carry (see the card). The call site maps one to the other
// with a five-line initialiser call, specified in the card.
//
// Pure values only: no Metal, no AppKit, no I/O, and StereoLookStageSource.swift
// is not edited.
import Foundation

/// The seven conditions matches() tests, by name.
public enum StereoAdmissionField: String, Equatable, Sendable, CaseIterable {
    case session
    case source
    case sourceGeneration
    case acceptanceEpoch
    case selectedVideoIndex
    case uncroppedWidth
    case uncroppedHeight
}

/// Why an admission did not match.
public enum StereoAdmissionMismatch: Error, Equatable, Sendable, CustomStringConvertible {
    /// The admission and the incoming pull disagree on this field.
    case valueMismatch(field: StereoAdmissionField, expected: String, actual: String)
    /// The admission itself carries a value the rule cannot accept.
    case unusableValue(field: StereoAdmissionField, value: Int)

    public var description: String {
        switch self {
        case .valueMismatch(let field, let expected, let actual):
            return "stereo admission \(field.rawValue) mismatch: expected \(expected), got \(actual)"
        case .unusableValue(let field, let value):
            return "stereo admission \(field.rawValue) is unusable: \(value)"
        }
    }
}

/// The verdict: the same answer matches() gives, with the reason when it is no.
public enum StereoAdmissionVerdict: Equatable, Sendable {
    case matches
    case mismatch(StereoAdmissionMismatch)

    /// The Bool matches() returns.
    public var matched: Bool {
        if case .matches = self { return true }
        return false
    }

    /// The reason, or nil when the admission matched.
    public var mismatch: StereoAdmissionMismatch? {
        if case .mismatch(let mismatch) = self { return mismatch }
        return nil
    }
}

/// The seven compared values as a plain value, so the rule can be reported and
/// tested without the @_spi admission initialiser.
public struct StereoAdmissionSnapshot: Equatable, Sendable {
    public let session: UUID
    public let source: String
    public let sourceGeneration: UInt64
    public let acceptanceEpoch: UInt64
    public let selectedVideoIndex: Int
    public let uncroppedWidth: Int
    public let uncroppedHeight: Int

    public init(session: UUID, source: String, sourceGeneration: UInt64, acceptanceEpoch: UInt64,
                selectedVideoIndex: Int, uncroppedWidth: Int, uncroppedHeight: Int) {
        self.session = session
        self.source = source
        self.sourceGeneration = sourceGeneration
        self.acceptanceEpoch = acceptanceEpoch
        self.selectedVideoIndex = selectedVideoIndex
        self.uncroppedWidth = uncroppedWidth
        self.uncroppedHeight = uncroppedHeight
    }

}

/// Reports the rule matches() applies, in the same order: session, source,
/// sourceGeneration, acceptanceEpoch, then the three self-checks.
/// A nil incoming generation never matches, exactly as matches() behaves.
public func stereoAdmissionVerdict(accepted: StereoAdmissionSnapshot,
                                   session: UUID,
                                   source: String,
                                   sourceGeneration: UInt64?,
                                   acceptanceEpoch: UInt64) -> StereoAdmissionVerdict {
    guard accepted.session == session else {
        return .mismatch(.valueMismatch(field: .session,
                                        expected: accepted.session.uuidString,
                                        actual: session.uuidString))
    }
    guard accepted.source == source else {
        return .mismatch(.valueMismatch(field: .source,
                                        expected: accepted.source,
                                        actual: source))
    }
    guard let sourceGeneration, accepted.sourceGeneration == sourceGeneration else {
        return .mismatch(.valueMismatch(field: .sourceGeneration,
                                        expected: String(accepted.sourceGeneration),
                                        actual: sourceGeneration.map(String.init) ?? "none"))
    }
    guard accepted.acceptanceEpoch == acceptanceEpoch else {
        return .mismatch(.valueMismatch(field: .acceptanceEpoch,
                                        expected: String(accepted.acceptanceEpoch),
                                        actual: String(acceptanceEpoch)))
    }
    guard accepted.selectedVideoIndex >= 0 else {
        return .mismatch(.unusableValue(field: .selectedVideoIndex, value: accepted.selectedVideoIndex))
    }
    guard accepted.uncroppedWidth > 0 else {
        return .mismatch(.unusableValue(field: .uncroppedWidth, value: accepted.uncroppedWidth))
    }
    guard accepted.uncroppedHeight > 0 else {
        return .mismatch(.unusableValue(field: .uncroppedHeight, value: accepted.uncroppedHeight))
    }
    return .matches
}
