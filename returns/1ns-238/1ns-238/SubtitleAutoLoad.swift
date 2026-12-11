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

/// 1ns-238 (CONF-global-sub-auto): mpv's sub-auto mode as a typed value. The
/// raw values are exactly the four strings mpv accepts; the value is
/// case-significant ("All" is not "all").
public enum SubtitleAutoLoadMode: String, Equatable, Sendable, CaseIterable {
    case no, exact, fuzzy, all
    public init?(configured: String) {
        self.init(rawValue: configured)
    }
}

/// 1ns-238: a configured sub-auto value that is not one of the four modes,
/// carrying the string that was refused; and a search-path refusal from the
/// 237 seam passed through so a configured candidates call never fails
/// silently. parseMode never defaults: an unknown or empty value is
/// .unknownMode(the value as given).
public enum SubtitleAutoLoadRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case unknownMode(String)
    case badSearchPath(SubtitleSearchPathRefusal)
    public var description: String {
        switch self {
        case .unknownMode(let value): return "unknown sub-auto mode: \"\(value)\""
        case .badSearchPath(let refusal): return refusal.description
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


    /// 1ns-238: parse the configured sub-auto value. Never defaults: an
    /// unknown or empty value is `.unknownMode(the value as given)`.
    public static func parseMode(_ configured: String) -> Result<SubtitleAutoLoadMode, SubtitleAutoLoadRefusal> {
        guard let mode = SubtitleAutoLoadMode(configured: configured) else {
            return .failure(.unknownMode(configured))
        }
        return .success(mode)
    }

    /// 1ns-238: discovery under a mode, over a caller-supplied listing per
    /// directory. `.no` returns an empty array and reads no listing. `.exact`
    /// keeps only exact-basename matches. `.fuzzy` is today's behaviour
    /// (exact first, then tagged, each sorted by path). `.all` also carries
    /// files whose basename does not match the video, with `tag == nil`,
    /// still only the known subtitle extensions. Directory order from the
    /// 237 seam is preserved in every mode.
    public static func candidates(mode: SubtitleAutoLoadMode, forVideoPath videoPath: String, searchPaths: [String], entriesByDirectory: [String: [String]]) -> Result<[Candidate], SubtitleAutoLoadRefusal> {
        switch mode {
        case .no:
            return .success([])
        case .exact, .fuzzy:
            switch discover(forVideoPath: videoPath, searchPaths: searchPaths, entriesByDirectory: entriesByDirectory) {
            case .failure(let refusal): return .failure(.badSearchPath(refusal))
            case .success(let found):
                if mode == .exact { return .success(found.filter { $0.tag == nil }) }
                return .success(found)
            }
        case .all:
            let baseName = ((videoPath as NSString).deletingPathExtension as NSString).lastPathComponent
            guard !baseName.isEmpty else { return .success([]) }
            switch searchDirectories(forVideoPath: videoPath, searchPaths: searchPaths) {
            case .failure(let refusal): return .failure(.badSearchPath(refusal))
            case .success(let dirs):
                var out: [Candidate] = []
                for dir in dirs {
                    guard let entries = entriesByDirectory[dir] else { continue }
                    out.append(contentsOf: match(entries: entries, inDirectory: dir, baseName: baseName))
                    out.append(contentsOf: unmatched(entries: entries, inDirectory: dir, baseName: baseName))
                }
                return .success(out)
            }
        }
    }

    /// 1ns-238: the file-system form of moded discovery, mirroring the 237
    /// pair: listings collected per directory, the same symlink rule applied,
    /// then the pure function.
    public static func candidates(mode: SubtitleAutoLoadMode, forVideoPath videoPath: String, searchPaths: [String]) -> Result<[Candidate], SubtitleAutoLoadRefusal> {
        if mode == .no { return .success([]) }
        switch searchDirectories(forVideoPath: videoPath, searchPaths: searchPaths) {
        case .failure(let refusal): return .failure(.badSearchPath(refusal))
        case .success(let dirs):
            var listings: [String: [String]] = [:]
            for dir in dirs {
                guard let entries = try? FileManager.default.contentsOfDirectory(atPath: dir) else { continue }
                listings[dir] = entries.filter { isLoadableFile(dir == "." ? $0 : (dir as NSString).appendingPathComponent($0)) }
            }
            return candidates(mode: mode, forVideoPath: videoPath, searchPaths: searchPaths, entriesByDirectory: listings)
        }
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


    /// 1ns-238: subtitle-extension files in one directory whose basename
    /// neither equals the video's nor tags it, carried with `tag == nil` and
    /// sorted by path. Only used by `.all`.
    private static func unmatched(entries: [String], inDirectory dir: String, baseName: String) -> [Candidate] {
        var other: [Candidate] = []
        for entry in entries {
            let e = entry as NSString
            let ext = e.pathExtension.lowercased()
            guard extensions.contains(ext) else { continue }
            let nameNoExt = e.deletingPathExtension
            guard nameNoExt != baseName else { continue }
            if nameNoExt.hasPrefix(baseName + "."), !nameNoExt.dropFirst(baseName.count + 1).isEmpty { continue }
            let full = dir == "." ? entry : (dir as NSString).appendingPathComponent(entry)
            let format = ext == "ssa" ? "ass" : ext
            other.append(Candidate(path: full, tag: nil, format: format))
        }
        return other.sorted { $0.path < $1.path }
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
