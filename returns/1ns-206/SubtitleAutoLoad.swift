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

    /// Default sub-file-paths search folders, in order (CONF-global-sub-file-paths,
    /// 1ns-203). Searched under the film's folder only.
    public static let subFilePathsDefault: [String] = ["sub", "Sub", "subs", "Subs", "subtitles", "Subtitles"]

    /// Matches one directory entry against the film's basename: the subtitle
    /// extension set, an exact-basename match (tag nil) or a language-tagged
    /// match. Shared by discover and the ordered folder search; pure.
    static func matchSidecar(_ entry: String, baseName: String) -> (tag: String?, format: String)? {
        let e = entry as NSString
        let ext = e.pathExtension.lowercased()
        guard extensions.contains(ext) else { return nil }
        let nameNoExt = e.deletingPathExtension
        let format = ext == "ssa" ? "ass" : ext
        if nameNoExt == baseName { return (nil, format) }
        if nameNoExt.hasPrefix(baseName + ".") {
            let tag = String(nameNoExt.dropFirst(baseName.count + 1))
            guard !tag.isEmpty else { return nil }
            return (tag, format)
        }
        return nil
    }

    /// Joins path components, skipping empty ones; never produces a leading
    /// or doubled separator. Pure.
    static func joinedPath(_ parts: [String]) -> String {
        var out = ""
        for p in parts where !p.isEmpty {
            out = out.isEmpty ? p : (out as NSString).appendingPathComponent(p)
        }
        return out
    }

    /// Pure resolution of the ordered folder search (CONF-global-sub-file-paths,
    /// 1ns-203). `listings` is the content of the film's folder (folder "") and
    /// of each named subfolder, IN SEARCH ORDER. Matching is matchSidecar per
    /// entry. The first folder in the given order that holds a file name wins:
    /// the same file name in a later folder is shadowed and never returned.
    /// Within one folder the order is today's: exact-basename matches by path,
    /// then tagged matches by path. Candidate paths are only ever
    /// filmDir[/folder]/entry: no path outside the film's folder is
    /// constructed. Shadowing is by the exact file-name string; whether two
    /// folder names that differ only in case are one folder is the file
    /// system's property, the code names each folder as given.
    public static func resolveSearchOrder(filmDir: String, baseName: String, listings: [(folder: String, entries: [String])]) -> [Candidate] {
        var won: Set<String> = []
        var out: [Candidate] = []
        for (folder, entries) in listings {
            var exact: [Candidate] = []
            var tagged: [Candidate] = []
            for entry in entries {
                guard !won.contains(entry), let m = matchSidecar(entry, baseName: baseName) else { continue }
                let full = joinedPath([filmDir, folder, entry])
                let candidate = Candidate(path: full, tag: m.tag, format: m.format)
                if m.tag == nil { exact.append(candidate) } else { tagged.append(candidate) }
            }
            let inFolder = exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }
            for c in inFolder { won.insert((c.path as NSString).lastPathComponent) }
            out.append(contentsOf: inFolder)
        }
        return out
    }

    /// sub-file-paths discovery (CONF-global-sub-file-paths, 1ns-203): searches
    /// the film's folder, then each named folder IN ORDER under the film's
    /// folder, first hit per file name wins. A named folder is a single path
    /// component: empty names, ".", "..", and names containing a separator are
    /// skipped, so the search never leaves the film's folder. Unreadable or
    /// missing folders contribute nothing. With an empty searchPaths the
    /// result equals today's discover(forVideoPath:).
    public static func discover(forVideoPath videoPath: String, searchPaths: [String]) -> [Candidate] {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let base = ns.deletingPathExtension as NSString
        let baseName = base.lastPathComponent
        guard !baseName.isEmpty else { return [] }
        let listDir = dir.isEmpty ? "." : dir
        var listings: [(folder: String, entries: [String])] = []
        let root = (try? FileManager.default.contentsOfDirectory(atPath: listDir)) ?? []
        listings.append(("", root.filter { isLoadableFile(joinedPath([dir, $0])) }))
        for name in searchPaths {
            guard !name.isEmpty, name != ".", name != "..", !name.contains("/") else { continue }
            let folderPath = joinedPath([listDir, name])
            let entries = (try? FileManager.default.contentsOfDirectory(atPath: folderPath)) ?? []
            listings.append((name, entries.filter { isLoadableFile(joinedPath([dir, name, $0])) }))
        }
        return resolveSearchOrder(filmDir: dir, baseName: baseName, listings: listings)
    }

    /// Typed refusal reason for a font attachment (CONF-global-embeddedfonts, 1ns-206).
    public enum FontRefusal: String, Equatable, Sendable {
        case embeddedFontsDisabled
    }

    /// A font attachment named by the subtitle stream, or its refusal.
    /// Carries the attachment NAME only, never a path.
    public enum FontAttachment: Equatable, Sendable {
        case available(name: String)
        case refused(name: String, reason: FontRefusal)
    }

    /// CONF-global-embeddedfonts (1ns-206): the policy over the film's own
    /// attachment list. With `no`, every font attachment the subtitle stream
    /// names is reported as refused with the typed reason and the caller gets
    /// no font (no available case exists in the result); with `yes`, every
    /// attachment is returned. The input IS the film's attachment list and
    /// the output only ever echoes names from it, in input order: no font is
    /// ever read from, or resolved against, a path outside the film's own
    /// attachments. Pure, no I/O.
    public static func fontAttachments(_ names: [String], embeddedFonts: Bool) -> [FontAttachment] {
        names.map { embeddedFonts ? .available(name: $0) : .refused(name: $0, reason: .embeddedFontsDisabled) }
    }

    /// Regular-file probe shared by the discovery paths (verbatim move of the
    /// symlink rule from discover(forVideoPath:)): each link target resolves
    /// against the LINK's own directory (never the process CWD), at most 8
    /// hops, and the final target must be a regular file. Directories, broken
    /// links, loops and special files are not loadable tracks.
    static func isLoadableFile(_ full: String) -> Bool {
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
        return isRegularTarget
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
            guard let m = matchSidecar(entry, baseName: baseName) else { continue }
            let full = listDir == "." ? entry : (listDir as NSString).appendingPathComponent(entry)
            // Discover files only (isLoadableFile). The candidate identity
            // stays the discovered path, never the resolved target.
            guard isLoadableFile(full) else { continue }
            let candidate = Candidate(path: full, tag: m.tag, format: m.format)
            if m.tag == nil { exact.append(candidate) } else { tagged.append(candidate) }
        }
        return exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }
    }
}
