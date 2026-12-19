// GorAVDecodeLine.swift (M1a): the decode line's one-shot rule and its reason states.
// Observation only: nothing here decides, delays or refuses a decode.
//
// The line states which zero-copy outcome an open reached, and why. The formatter's own
// vocabulary is reused unchanged (GorAVLogLines.decodeLine), including its rule that a nil
// reason with the default placeholder means the ordinary software path, not a fallback.
// So a confirmed fallback must never print that placeholder: it prints the recorded token,
// or the honest word unknown when the reason was never recorded. Four states, one line each:
//
//   zero-copy frame                -> zero-copy=yes reason=none
//   software, reason recorded      -> zero-copy=no  reason=<recorded token>
//   software, armed but no reason  -> zero-copy=no  reason=unknown
//   software, never armed          -> zero-copy=no  reason=none
import Foundation

public enum GorAVDecodeLine {
    /// The one-shot rule: the line belongs to an open, not to a frame. The decoder re-arms
    /// this when an open begins and takes it on the first frame whose outcome is known, so a
    /// film prints the line once and a reopened film prints it again. Value type, no lock:
    /// the decoder touches it only inside its own serial queue turn.
    public struct Gate: Equatable, Sendable {
        private var emitted = false
        public init() {}
        /// True exactly once per armed open.
        public mutating func take() -> Bool {
            if emitted { return false }
            emitted = true
            return true
        }
        /// A new open begins.
        public mutating func rearm() { emitted = false }
        public var hasEmitted: Bool { emitted }
    }

    /// The token a platform without VideoToolbox already uses elsewhere in the engine, reused
    /// here rather than invented.
    public static let unavailablePlatformToken = "vt-unavailable-platform"

    /// The reason to print, from the receipt's own values and nothing else. A recorded reason
    /// always wins; otherwise the one attach result that names a cause is translated, and every
    /// other result stays unnamed rather than guessed at.
    public static func reason(recorded: String?, attachResult: Int?) -> String? {
        if let recorded { return recorded }
        guard let attachResult else { return nil }
        return attachResult == -2 ? unavailablePlatformToken : nil
    }

    /// The four states above, ordered so a fallback is never called ordinary.
    ///
    /// The inputs are the receipt's own evidence, not a permission flag: `attempted` means a VT
    /// attach was requested for this file, `fallbackArmed` means the session is now decoding
    /// software after a hardware failure. A hardware path counts as attempted when either is set.
    /// An environment flag that merely arms the zero-copy code path is NOT evidence that anything
    /// was tried, so it never appears here: on a platform or file where nothing was attempted the
    /// line must read reason=none, the ordinary software path, not an unnamed fallback.
    public static func line(zeroCopy: Bool, attempted: Bool, fallbackArmed: Bool,
                            recordedReason: String?) -> String {
        if zeroCopy { return GorAVLogLines.decodeLine(zeroCopy: true, reason: nil) }
        if let recordedReason { return GorAVLogLines.decodeLine(zeroCopy: false, reason: recordedReason) }
        if attempted || fallbackArmed {
            return GorAVLogLines.decodeLine(zeroCopy: false, reason: nil, placeholder: "unknown")
        }
        return GorAVLogLines.decodeLine(zeroCopy: false, reason: nil)
    }
}
