import Foundation

/// 1ns-237 (CONF-global-sub-file-paths): a configured search-path entry that
/// is not a plain directory name. mpv's sub-file-paths list is directory
/// NAMES, so a path is refused rather than guessed at.
public enum SubtitleSearchPathRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case notADirectoryName(String)
    public var description: String {
        switch self {
        case .notADirectoryName(let entry): return "not a directory name: \"\(entry)\""
        }
    }
}

/// R7 (arch-195b): external subtitle auto-load discovery. Given a playing
/// video's local path, finds sibling sidecar files: exact-basename matches
/// (movie.srt next to movie.mp4) and language-tagged matches (movie.en.srt).
/// Deterministic order: exact basename first, then tagged matches sorted by
/// tag. Unknown extensions are never returned (they fail at load time as
/// typed refusals via SubtitleTrack.load). Discovery only; no parsing here.
public enum SubtitleAutoLoad {

    public static let extensions: Set<String> = ["srt", "vtt", "ass", "ssa"]

    public struct Candidate: Equatable, Sendable {
        public let path: String
        /// nil for an exact-basename match; otherwise the tag between the
        /// video basename and the extension (usually a language code).
        public let tag: String?
        public let format: String
        public init(path: String, tag: String?, format: String) {
            self.path = path
            self.tag = tag
            self.format = format
        }
    }

    /// 1ns-237: the directory list discovery walks. The video's own
    /// directory first, then each configured entry as a subdirectory of it,
    /// in configured order, a repeated entry collapsing to its first
    /// occurrence. An empty list returns exactly the video's directory. An
    /// entry that is empty, absolute, contains `..` as a component or
    /// contains a path separator is `.notADirectoryName(entry)`: mpv's list
    /// is directory names, so a path is refused rather than guessed at.
    public static func searchDirectories(forVideoPath videoPath: String, searchPaths: [String]) -> Result<[String], SubtitleSearchPathRefusal> {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let listDir = dir.isEmpty ? "." : dir
        var dirs = [listDir]
        var seen = Set<String>()
        for entry in searchPaths {
            guard !entry.isEmpty, !(entry as NSString).isAbsolutePath,
                  !entry.contains("/"), entry != ".." else {
                return .failure(.notADirectoryName(entry))
            }
            if seen.insert(entry).inserted {
                dirs.append((listDir as NSString).appendingPathComponent(entry))
            }
        }
        return .success(dirs)
    }

    /// 1ns-237: discovery over a caller-supplied listing per directory, so
    /// the whole seam is testable without the file system. Candidate order is
    /// directory order; inside one directory today's order holds (exact
    /// basename first, then tagged, each sorted by path). A directory with no
    /// listing in the map contributes nothing and is not an error, because a
    /// search list normally names directories that do not exist. No candidate
    /// anywhere is an empty result, never a refusal.
    public static func discover(forVideoPath videoPath: String, searchPaths: [String], entriesByDirectory: [String: [String]]) -> Result<[Candidate], SubtitleSearchPathRefusal> {
        let baseName = ((videoPath as NSString).deletingPathExtension as NSString).lastPathComponent
        guard !baseName.isEmpty else { return .success([]) }
        switch searchDirectories(forVideoPath: videoPath, searchPaths: searchPaths) {
        case .failure(let refusal): return .failure(refusal)
        case .success(let dirs):
            var out: [Candidate] = []
            for dir in dirs {
                guard let entries = entriesByDirectory[dir] else { continue }
                out.append(contentsOf: match(entries: entries, inDirectory: dir, baseName: baseName))
            }
            return .success(out)
        }
    }

    /// 1ns-237: the file-system form of the configured discovery. Listings
    /// are collected per directory and filtered through the same symlink
    /// rule as before (target resolved against the link's own directory, at
    /// most 8 hops, final target a regular file); a directory that cannot be
    /// listed contributes nothing, exactly as today.
    public static func discover(forVideoPath videoPath: String, searchPaths: [String]) -> Result<[Candidate], SubtitleSearchPathRefusal> {
        switch searchDirectories(forVideoPath: videoPath, searchPaths: searchPaths) {
        case .failure(let refusal): return .failure(refusal)
        case .success(let dirs):
            var listings: [String: [String]] = [:]
            for dir in dirs {
                guard let entries = try? FileManager.default.contentsOfDirectory(atPath: dir) else { continue }
                listings[dir] = entries.filter { isLoadableFile(dir == "." ? $0 : (dir as NSString).appendingPathComponent($0)) }
            }
            return discover(forVideoPath: videoPath, searchPaths: searchPaths, entriesByDirectory: listings)
        }
    }

    /// Deterministic candidates for `videoPath`. Returns [] when the video
    /// path has no usable basename or the directory cannot be listed; an
    /// empty result is a fact (no sidecars), never an error. Thin wrapper
    /// over the configured seam with an empty search-path list, so behaviour
    /// is unchanged when `sub-file-paths` is empty (the default state today).
    public static func discover(forVideoPath videoPath: String) -> [Candidate] {
        guard case .success(let found) = discover(forVideoPath: videoPath, searchPaths: []) else { return [] }
        return found
    }

    /// Name-based matching inside one directory: exact basename first, then
    /// tagged, each sorted by path. The candidate identity is the discovered
    /// path, never a resolved target; `ssa` normalises to `ass`.
    private static func match(entries: [String], inDirectory dir: String, baseName: String) -> [Candidate] {
        var exact: [Candidate] = []
        var tagged: [Candidate] = []
        for entry in entries {
            let e = entry as NSString
            let ext = e.pathExtension.lowercased()
            guard extensions.contains(ext) else { continue }
            let nameNoExt = e.deletingPathExtension
            let full = dir == "." ? entry : (dir as NSString).appendingPathComponent(entry)
            let format = ext == "ssa" ? "ass" : ext
            if nameNoExt == baseName {
                exact.append(Candidate(path: full, tag: nil, format: format))
            } else if nameNoExt.hasPrefix(baseName + ".") {
                let tag = String(nameNoExt.dropFirst(baseName.count + 1))
                guard !tag.isEmpty else { continue }
                tagged.append(Candidate(path: full, tag: tag, format: format))
            }
        }
        return exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }
    }

    /// Symlink handling is explicit so it behaves identically whether
    /// attributesOfItem follows the final link or reports the link itself
    /// (corelibs-foundation differs by release): each link target resolves
    /// against the LINK's own directory (never the process CWD), at most 8
    /// hops, and the final target must be a regular file. Directories, broken
    /// links, loops and special files (FIFO/socket/device) are not loadable
    /// tracks.
    private static func isLoadableFile(_ full: String) -> Bool {
        var probe = full
        var hops = 0
        while hops <= 8 {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: probe),
                  let type = attributes[.type] as? FileAttributeType else { return false }
            if type == .typeRegular { return true }
            guard type == .typeSymbolicLink else { return false }
            hops += 1
            guard let dest = try? FileManager.default.destinationOfSymbolicLink(atPath: probe) else { return false }
            probe = (dest as NSString).isAbsolutePath ? dest
                : ((probe as NSString).deletingLastPathComponent as NSString).appendingPathComponent(dest)
        }
        return false
    }
}
