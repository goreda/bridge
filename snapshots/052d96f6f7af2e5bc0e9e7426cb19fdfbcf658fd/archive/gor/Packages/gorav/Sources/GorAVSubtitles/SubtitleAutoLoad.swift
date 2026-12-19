import Foundation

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


    /// Why an entry that looked like a sidecar was not returned as a candidate.
    public enum SkipReason: Equatable, Sendable, CustomStringConvertible {
        /// A directory, a FIFO, a socket or a device: not a loadable track.
        case notARegularFile
        /// attributesOfItem threw, or carried no type: the entry could not be read at all.
        case attributesUnreadable
        /// A symbolic link whose target could not be read.
        case symlinkUnresolved
        /// More than eight symbolic-link hops.
        case symlinkLoop
        /// A tagged name whose tag is empty ("movie..srt").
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

    /// One entry that was looked at and not returned, with the reason. The path is the
    /// discovered path, never the resolved link target.
    public struct SkippedEntry: Equatable, Sendable {
        public let path: String
        public let reason: SkipReason
        public init(path: String, reason: SkipReason) { self.path = path; self.reason = reason }
    }

    /// Why discovery could not list the directory at all.
    public enum DiscoveryRefusal: Equatable, Sendable, CustomStringConvertible {
        /// The video path has no basename to match against.
        case noUsableBasename
        /// contentsOfDirectory threw for this directory: a permission, IO or mount fault.
        case directoryUnreadable(String)
        public var description: String {
            switch self {
            case .noUsableBasename: return "noUsableBasename"
            case .directoryUnreadable(let d): return "directoryUnreadable(\(d))"
            }
        }
    }

    /// The whole discovery answer: what was found, what was skipped and why, or the reason
    /// the directory could not be listed. An empty candidate list inside `.listed` is the
    /// fact "no sidecars here"; `.refused` is a fault and is never the same thing.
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

    /// Deterministic candidates for `videoPath`. Returns [] when the video
    /// path has no usable basename or the directory cannot be listed; an
    /// empty result is a fact (no sidecars), never an error. The same answer,
    /// with the reason, is `discoverOutcome(forVideoPath:)`.
    public static func discover(forVideoPath videoPath: String) -> [Candidate] {
        discoverOutcome(forVideoPath: videoPath).candidates
    }

    /// The whole answer: the candidates, every sidecar-looking entry that was
    /// skipped with its reason, or the reason the directory could not be listed.
    /// `discover` is this answer's candidate list, so nothing about which files
    /// are returned changes.
    public static func discoverOutcome(forVideoPath videoPath: String) -> Discovery {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let base = ns.deletingPathExtension as NSString
        let baseName = base.lastPathComponent
        guard !baseName.isEmpty else { return .refused(.noUsableBasename) }
        let listDir = dir.isEmpty ? "." : dir
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: listDir) else {
            return .refused(.directoryUnreadable(listDir))
        }
        var exact: [Candidate] = []
        var tagged: [Candidate] = []
        var skipped: [SkippedEntry] = []
        for entry in entries {
            let e = entry as NSString
            let ext = e.pathExtension.lowercased()
            guard extensions.contains(ext) else { continue }
            let nameNoExt = e.deletingPathExtension
            let full = listDir == "." ? entry : (listDir as NSString).appendingPathComponent(entry)
            // Discover files only. Symlink handling is explicit so it behaves
            // identically whether attributesOfItem follows the final link or
            // reports the link itself (corelibs-foundation differs by release):
            // each link target resolves against the LINK's own directory (never
            // the process CWD), at most 8 hops, and the final target must be a
            // regular file. Directories, broken links, loops and special files
            // (FIFO/socket/device) are not loadable tracks. The candidate
            // identity stays the discovered path, never the resolved target.
            var probe = full
            var hops = 0
            var isRegularTarget = false
            var skipReason: SkipReason?
            while hops <= 8 {
                guard let attributes = try? FileManager.default.attributesOfItem(atPath: probe),
                      let type = attributes[.type] as? FileAttributeType else {
                    skipReason = .attributesUnreadable
                    break
                }
                if type == .typeRegular { isRegularTarget = true; break }
                guard type == .typeSymbolicLink else {
                    skipReason = .notARegularFile
                    break
                }
                hops += 1
                guard let dest = try? FileManager.default.destinationOfSymbolicLink(atPath: probe) else {
                    skipReason = .symlinkUnresolved
                    break
                }
                probe = (dest as NSString).isAbsolutePath ? dest
                    : ((probe as NSString).deletingLastPathComponent as NSString).appendingPathComponent(dest)
                // Temporary fix under measurement: a destination that resolves but does not exist is an
                // unresolved link, not an unreadable one. Keep the two apart.
                guard FileManager.default.fileExists(atPath: probe) else {
                    skipReason = .symlinkUnresolved
                    break
                }
            }
            guard isRegularTarget else {
                skipped.append(SkippedEntry(path: full, reason: skipReason ?? .symlinkLoop))
                continue
            }
            let format = ext == "ssa" ? "ass" : ext
            if nameNoExt == baseName {
                exact.append(Candidate(path: full, tag: nil, format: format))
            } else if nameNoExt.hasPrefix(baseName + ".") {
                let tag = String(nameNoExt.dropFirst(baseName.count + 1))
                guard !tag.isEmpty else {
                    skipped.append(SkippedEntry(path: full, reason: .emptyTag))
                    continue
                }
                tagged.append(Candidate(path: full, tag: tag, format: format))
            }
        }
        let ordered = exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }
        return .listed(candidates: ordered, skipped: skipped)
    }
}
