import Foundation

/// R7 (arch-195b): external subtitle auto-load discovery, with the refusal named.
/// Given a playing video's local path, finds sibling sidecar files: exact-basename
/// matches (movie.srt next to movie.mp4) and language-tagged matches (movie.en.srt).
/// A folder that cannot be read is a refusal that names the folder and the reason,
/// never an empty list that reads the same as "this video has no sidecars".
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

    /// Why discovery answered nothing. Two different facts, two cases.
    public enum DiscoveryRefusal: Equatable, Sendable {
        /// The video path has no usable basename, so no sibling can be named.
        case noUsableBasename
        /// The folder could not be listed; carries the folder and what the system said.
        case unreadableDirectory(path: String, reason: String)
    }

    /// Discovery's answer: the candidates it found (possibly none), or the refusal that names why.
    public enum Discovery: Equatable, Sendable {
        case found([Candidate])
        case refused(DiscoveryRefusal)
    }

    /// Deterministic candidates for `videoPath`, or the refusal that names why there are none.
    public static func discoverOutcome(forVideoPath videoPath: String) -> Discovery {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let base = ns.deletingPathExtension as NSString
        let baseName = base.lastPathComponent
        guard !baseName.isEmpty else { return .refused(.noUsableBasename) }
        let listDir = dir.isEmpty ? "." : dir
        let entries: [String]
        do {
            entries = try FileManager.default.contentsOfDirectory(atPath: listDir)
        } catch {
            return .refused(.unreadableDirectory(path: listDir, reason: error.localizedDescription))
        }
        var exact: [Candidate] = []
        var tagged: [Candidate] = []
        for entry in entries {
            let e = entry as NSString
            let ext = e.pathExtension.lowercased()
            guard extensions.contains(ext) else { continue }
            let nameNoExt = e.deletingPathExtension
            let full = listDir == "." ? entry : (listDir as NSString).appendingPathComponent(entry)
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
        return .found(exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path })
    }

    /// The shipped read, unchanged for its callers: the candidates, and [] for every refusal.
    public static func discover(forVideoPath videoPath: String) -> [Candidate] {
        if case .found(let candidates) = discoverOutcome(forVideoPath: videoPath) { return candidates }
        return [Candidate(path: "", tag: nil, format: "")]
    }
}
