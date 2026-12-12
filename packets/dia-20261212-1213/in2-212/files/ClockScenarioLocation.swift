// Clock scenarios: one source for the path, and a predicate for the stale header.
// Row: CLOCK-PATH-STALE (refill r1, rank 5).
//
// ClockScenarioReplay.swift's header says, at line 4:
//
//     // Replays kits/clock-scenarios/scenarios.json against the production AVSyncDecider.
//
// That path does not exist in the tree: `kits/` has no `clock-scenarios`
// directory. The fixture lives under `archive/kits/clock-scenarios/scenarios.json`
// (the refill's absence proof, quoted as its measurement). A reader who follows
// the header finds nothing, and a replay that builds its own path from the
// header would look in the wrong place.
//
// This file does not edit the header - a comment-only change is not a card - and
// it does not wire the replay. It gives the path one home: the documented string
// and the real string as named constants, a resolver that tries them in order and
// refuses with the list it tried, and a predicate that answers the header's own
// question - is the documented path real? - so the staleness is measurable
// instead of being a sentence someone has to remember.
//
// Pure values only: no filesystem access, no I/O, Linux-buildable.
import Foundation

/// The fixture's file name.
public let clockScenarioFileName = "scenarios.json"

/// What the replay's header claims, verbatim from line 4.
public let clockScenarioDocumentedPath = "kits/clock-scenarios/" + clockScenarioFileName

/// Where the fixture actually is.
public let clockScenarioRepoPath = "archive/kits/clock-scenarios/" + clockScenarioFileName

/// Which of the two candidates answered.
public enum ClockScenarioOrigin: String, Equatable, Sendable {
    /// The path the header names.
    case documented
    /// The archive path the tree actually carries.
    case archive
}

/// A resolved fixture path and which candidate it came from.
public struct ClockScenarioResolution: Equatable, Sendable {
    public let path: String
    public let origin: ClockScenarioOrigin

    public init(path: String, origin: ClockScenarioOrigin) {
        self.path = path
        self.origin = origin
    }
}

/// Why no fixture was resolved.
public enum ClockScenarioRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// Neither candidate was readable; both are carried in the order tried.
    case notFound(searched: [String])
    /// No repo root, so neither candidate could be built.
    case noRoot

    public var description: String {
        switch self {
        case .notFound(let searched):
            return "clock scenarios not found; tried \(searched.count) path(s): \(searched.joined(separator: ", "))"
        case .noRoot:
            return "clock scenarios not resolved: no repo root given"
        }
    }
}

private func joined(_ root: String, _ relative: String) -> String {
    root.hasSuffix("/") ? root + relative : root + "/" + relative
}

/// Resolves the fixture: the documented path first, then the archive path, then
/// a refusal listing both. Only a path that was probed readable is returned.
public func resolveClockScenario(repoRoot: String?,
                                 isReadable: (String) -> Bool) -> Result<ClockScenarioResolution, ClockScenarioRefusal> {
    guard let repoRoot, !repoRoot.isEmpty else { return .failure(.noRoot) }
    let documented = joined(repoRoot, clockScenarioDocumentedPath)
    let archived = joined(repoRoot, clockScenarioRepoPath)
    if isReadable(documented) {
        return .success(ClockScenarioResolution(path: documented, origin: .documented))
    }
    if isReadable(archived) {
        return .success(ClockScenarioResolution(path: archived, origin: .archive))
    }
    return .failure(.notFound(searched: [documented, archived]))
}

/// The header's own claim, answered: true when the path the header names is not
/// there, which is the shipped state.
public func clockScenarioHeaderIsStale(repoRoot: String?,
                                       isReadable: (String) -> Bool) -> Bool {
    guard let repoRoot, !repoRoot.isEmpty else { return false }
    return !isReadable(joined(repoRoot, clockScenarioDocumentedPath))
}
