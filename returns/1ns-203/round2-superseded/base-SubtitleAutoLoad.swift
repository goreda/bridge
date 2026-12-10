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

    /// mpv sub-auto values (CONF-global-sub-auto, 1ns-202). Only `all` changes
    /// what discovery returns; every other value keeps today's list and order.
    public enum SubAuto: String, Equatable, Sendable {
        case no
        case exact
        case fuzzy
        case all
    }

    /// Pure ordering for sub-auto=all (CONF-global-sub-auto, 1ns-202): every
    /// discovered candidate is kept (all sidecars beside the film load, not
    /// only the first match) and the list is ordered by language preference,
    /// then by file name. A candidate whose tag equals an earlier preference
    /// entry (case-insensitive) sorts first; candidates with no matching tag
    /// (including exact-basename matches, which carry no tag) sort after all
    /// matched ones; ties sort by path. With an empty preference list the
    /// order is purely by file name. No I/O: the input is any candidate list.
    public static func orderedForSubAutoAll(_ candidates: [Candidate], languagePreference: [String]) -> [Candidate] {
        candidates.sorted { a, b in
            let ra = preferenceRank(of: a.tag, in: languagePreference)
            let rb = preferenceRank(of: b.tag, in: languagePreference)
            if ra != rb { return ra < rb }
            return a.path < b.path
        }
    }

    /// Rank of a tag in the preference list: the index of the first entry
    /// equal to the tag, case-insensitive; unmatched tags (and nil) rank
    /// after every matched one.
    static func preferenceRank(of tag: String?, in preference: [String]) -> Int {
        guard let tag, !tag.isEmpty else { return Int.max }
        for (i, entry) in preference.enumerated() where entry.compare(tag, options: .caseInsensitive) == .orderedSame {
            return i
        }
        return Int.max
    }

    /// sub-auto discovery (CONF-global-sub-auto, 1ns-202): with `all`, every
    /// sidecar beside the film is returned, ordered by language preference
    /// then file name (orderedForSubAutoAll over the full discovery list, so
    /// the caller loads every candidate, not only the first match). With any
    /// other value the result is today's discover(forVideoPath:) unchanged.
    public static func discover(forVideoPath videoPath: String, subAuto: SubAuto, languagePreference: [String] = []) -> [Candidate] {
        let found = discover(forVideoPath: videoPath)
        guard subAuto == .all else { return found }
        return orderedForSubAutoAll(found, languagePreference: languagePreference)
    }

    /// Deterministic candidates for `videoPath`. Returns [] when the video
    /// path has no usable basename or the directory cannot be listed; an
    /// empty result is a fact (no sidecars), never an error.
    public static func discover(forVideoPath videoPath: String) -> [Candidate] {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let base = ns.deletingPathExtension as NSString
        let baseName = base.lastPathComponent
        guard !baseName.isEmpty else { return [] }
        let listDir = dir.isEmpty ? "." : dir
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: listDir) else { return [] }
        var exact: [Candidate] = []
        var tagged: [Candidate] = []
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
            while hops <= 8 {
                guard let attributes = try? FileManager.default.attributesOfItem(atPath: probe),
                      let type = attributes[.type] as? FileAttributeType else { break }
                if type == .typeRegular { isRegularTarget = true; break }
                guard type == .typeSymbolicLink else { break }
                hops += 1
                guard let dest = try? FileManager.default.destinationOfSymbolicLink(atPath: probe) else { break }
                probe = (dest as NSString).isAbsolutePath ? dest
                    : ((probe as NSString).deletingLastPathComponent as NSString).appendingPathComponent(dest)
            }
            guard isRegularTarget else { continue }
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
}
