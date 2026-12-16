import Foundation

// A-arm support file for 1ns-303v2. It supplies only the surface that 1ns-302 and 1ns-303v2 add,
// so the BASE module compiles and the twelve checks can run against base behaviour. It is compiled
// into the A arm only: never into the B arm, never into a product file.
//
// It does not re-implement discovery. `discoverOutcome` delegates to the shipped `discover`, and the
// session's `discovery` reports only what the base session actually knows: its candidate list.

extension SubtitleAutoLoad {
    public enum SkipReason: Equatable, Sendable, CustomStringConvertible {
        case notARegularFile
        case attributesUnreadable
        case symlinkUnresolved
        case symlinkLoop
        case emptyTag
        public var description: String {
            switch self {
            case .notARegularFile: return "notARegularFile"
            case .attributesUnreadable: return "attributesUnreadable"
            case .symlinkUnresolved: return "symlinkUnresolved"
            case .symlinkLoop: return "symlinkLoop"
            case .emptyTag: return "emptyTag"
            }
        }
    }

    public struct SkippedEntry: Equatable, Sendable {
        public let path: String
        public let reason: SkipReason
        public init(path: String, reason: SkipReason) { self.path = path; self.reason = reason }
    }

    public enum DiscoveryRefusal: Equatable, Sendable, CustomStringConvertible {
        case noUsableBasename
        case directoryUnreadable(String)
        public var description: String {
            switch self {
            case .noUsableBasename: return "noUsableBasename"
            case .directoryUnreadable(let d): return "directoryUnreadable(\(d))"
            }
        }
    }

    public enum Discovery: Equatable, Sendable {
        case listed(candidates: [Candidate], skipped: [SkippedEntry])
        case refused(DiscoveryRefusal)
        public var candidates: [Candidate] {
            if case .listed(let candidates, _) = self { return candidates }
            return []
        }
        public var skipped: [SkippedEntry] {
            if case .listed(_, let skipped) = self { return skipped }
            return []
        }
        public var refusal: DiscoveryRefusal? {
            if case .refused(let refusal) = self { return refusal }
            return nil
        }
    }

    /// Delegates to the shipped discover. The base cannot report skips or a refused directory, so
    /// every answer is `.listed` with an empty skip list.
    public static func discoverOutcome(forVideoPath videoPath: String) -> Discovery {
        .listed(candidates: discover(forVideoPath: videoPath), skipped: [])
    }
}

extension SubtitleSidecarSession {
    /// Only what the base session knows: the candidate list it stored.
    public var discovery: SubtitleAutoLoad.Discovery {
        .listed(candidates: candidates, skipped: [])
    }
}
