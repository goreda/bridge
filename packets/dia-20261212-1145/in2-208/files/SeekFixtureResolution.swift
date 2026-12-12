// Seek fixture: where the five seek suites look, and a named refusal when it is
// not there.
// Row: SEEK-FIXTURE (refill r1, rank 1).
//
// The five seek suites in Sources/real-seek-tests cannot run from a clean
// checkout. Each exits 2 with `NOT_RUN missing_fixture=$GORAV_KIT/fixtures/
// seekcheck-src.mp4`, which is a bare string and an exit code: a reader cannot
// tell "the fixture is not in this checkout" from "the suite is broken", and
// nothing records where the suite looked. The absence is real and measured -
// `kits/` holds cue-batch-fixtures, e1-corpus, sidecar-fixtures, timepos-vectors
// and vtt-fixtures, and no `fixtures` directory; `seekcheck-src` appears in five
// test sources and in docs, never as a file.
//
// This file does not create the fixture (nobody on the desk can) and does not
// change any suite's behaviour. It types the search: an environment path wins
// when it is readable, the repo's own candidate is tried next, and when neither
// answers the refusal names every path that was tried, in order, so a clean
// checkout gets a reproducible verdict instead of a mystery exit 2.
//
// Pure values only: no filesystem access, no I/O. The caller injects the
// readability test, which is what makes the rule measurable on Linux.
import Foundation

/// The fixture's name, in one place.
public let seekFixtureFileName = "seekcheck-src.mp4"

/// The candidate the suites name today, relative to the kit root: RealSeekTests
/// resolves that root as `GORAV_KIT` or the current directory (:21) and appends
/// `/fixtures/seekcheck-src.mp4` (:22).
public let seekFixtureRepoPath = "fixtures/" + seekFixtureFileName

/// Where a resolved fixture came from.
public enum SeekFixtureOrigin: String, Equatable, Sendable {
    /// The caller passed an environment path and it was readable.
    case environment
    /// The repo's own candidate under the given root was readable.
    case repoKits
}

/// A fixture the caller may use, and where it came from.
public struct SeekFixtureResolution: Equatable, Sendable {
    public let path: String
    public let origin: SeekFixtureOrigin

    public init(path: String, origin: SeekFixtureOrigin) {
        self.path = path
        self.origin = origin
    }
}

/// Why no fixture was resolved.
public enum SeekFixtureRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// Every candidate was tried and none was readable. The paths are carried in
    /// the order they were tried - an empty list means nothing was tried at all.
    case notFound(searched: [String])
    /// No repo root was given, so the repo candidate could not be tried.
    case noRepoRoot(searched: [String])

    public var description: String {
        switch self {
        case .notFound(let searched):
            return "seek fixture not found; tried \(searched.count) path(s): \(searched.joined(separator: ", "))"
        case .noRepoRoot(let searched):
            return "seek fixture not resolved: no repo root given, so only \(searched.joined(separator: ", ")) was tried"
        }
    }
}

/// Resolves the seek fixture.
///
/// Order, stated once: an environment path (when non-empty and readable) wins;
/// otherwise `<kitRoot>/fixtures/seekcheck-src.mp4` when a root is given and that
/// path is readable; otherwise the refusal, naming what was tried.
/// An empty environment path is treated as absent, never as a path.
public func resolveSeekFixture(environmentPath: String?,
                               repoRoot: String?,
                               isReadable: (String) -> Bool) -> Result<SeekFixtureResolution, SeekFixtureRefusal> {
    var searched: [String] = []
    if let environmentPath, !environmentPath.isEmpty {
        searched.append(environmentPath)
        if isReadable(environmentPath) {
            return .success(SeekFixtureResolution(path: environmentPath, origin: .environment))
        }
    }
    guard let repoRoot, !repoRoot.isEmpty else {
        return .failure(.noRepoRoot(searched: searched))
    }
    let repoCandidate = repoRoot.hasSuffix("/")
        ? repoRoot + seekFixtureRepoPath
        : repoRoot + "/" + seekFixtureRepoPath
    searched.append(repoCandidate)
    if isReadable(repoCandidate) {
        return .success(SeekFixtureResolution(path: repoCandidate, origin: .repoKits))
    }
    return .failure(.notFound(searched: searched))
}
