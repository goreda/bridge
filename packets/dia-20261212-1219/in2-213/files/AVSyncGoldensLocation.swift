import Foundation

/// The fixture's one home, named once.
///
/// The checker takes the goldens path as its only argument and requires exactly one, so the file a run
/// needs was never named anywhere a caller could read: the documented home
/// (`kits/avsync-goldens/goldens.json`) is absent from the shipped tree and the fixture lives under
/// `archive/`. These constants are that fact, so a resolver - not a memory - finds it.
public let avsyncGoldensFileName = "goldens.json"
public let avsyncGoldensDocumentedPath = "kits/avsync-goldens/goldens.json"
public let avsyncGoldensRepoPath = "archive/kits/avsync-goldens/goldens.json"

/// Which home answered. A resolution that does not say where it came from cannot be audited.
public enum AVSyncGoldensOrigin: String, Equatable, Sendable {
    case documented
    case archive
}

public struct AVSyncGoldensResolution: Equatable, Sendable {
    public let path: String
    public let origin: AVSyncGoldensOrigin

    public init(path: String, origin: AVSyncGoldensOrigin) {
        self.path = path
        self.origin = origin
    }
}

/// A refusal is not a verdict: it names what was tried, in the order it was tried.
public enum AVSyncGoldensRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case notFound(searched: [String])
    case noRoot

    public var description: String {
        switch self {
        case .notFound(let searched):
            return "avsync goldens not found; tried: " + searched.joined(separator: ", ")
        case .noRoot:
            return "avsync goldens: no repository root to search from"
        }
    }
}

/// Resolve the fixture from a repository root: the documented home first, the archive second.
///
/// Only a path the probe accepted is ever returned, so a returned path is a readable path.
/// `isReadable` is injected so the rule is testable without a tree on disk.
public func resolveAVSyncGoldens(
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> Result<AVSyncGoldensResolution, AVSyncGoldensRefusal> {
    guard let root = repoRoot, !root.isEmpty else { return .failure(.noRoot) }
    let base = root.hasSuffix("/") ? String(root.dropLast()) : root
    let candidates: [(relative: String, origin: AVSyncGoldensOrigin)] = [
        (avsyncGoldensDocumentedPath, .documented),
        (avsyncGoldensRepoPath, .archive),
    ]
    var searched: [String] = []
    for candidate in candidates {
        let path = base + "/" + candidate.relative
        searched.append(path)
        if isReadable(path) {
            return .success(AVSyncGoldensResolution(path: path, origin: candidate.origin))
        }
    }
    return .failure(.notFound(searched: searched))
}

/// Does the documented home exist on this tree? On the shipped tree it does not, and that is the
/// reason the archive path is needed at all. Answered as a value so nobody has to remember a sentence.
public func avsyncGoldensDocumentedHomeIsPresent(
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> Bool {
    guard let root = repoRoot, !root.isEmpty else { return false }
    let base = root.hasSuffix("/") ? String(root.dropLast()) : root
    return isReadable(base + "/" + avsyncGoldensDocumentedPath)
}
