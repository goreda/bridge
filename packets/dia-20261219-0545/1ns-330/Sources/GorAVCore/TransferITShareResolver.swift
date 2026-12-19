import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// M2-a (PLAN.md v6 addendum :10, "http/transfer.it sources"): turn a transfer.it share
// page into the media URL the engine can open.
//
// OpenURLRouter already classifies a well-formed share link as .needsTransferResolver
// (Sources/GorAVCore/OpenURLRouter.swift:112) and malformed ones as
// .refused(.transferLinkShape) (:99-:106). Nothing consumed the resolver case, so a share
// link stopped there. This is the resolver behind it.
//
// The admission rule, and what it deliberately is not:
//   A share page almost always serves its media from a CDN host, not from transfer.it, so
//   "the media URL must be on the share page's host" would reject the real thing. No
//   evidence on this host establishes which CDN hosts the service actually uses, and
//   inventing an allowlist would be a guess. The rule is therefore:
//     - the media URL must be https, with no userinfo;
//     - when a chain probe is supplied, the redirect chain must END on the host the share
//       page itself named (that host or a subdomain of it), so a page cannot name a benign
//       URL that then bounces somewhere else.
//   What this cannot catch: a page that names an attacker host directly, and any chain when
//   no probe is supplied. The transport that supplies the probe is the caller's; the vectors
//   below pin both the checked and the unchecked behaviour.

public enum TransferITShareResolver {

    public enum Outcome: Equatable, Sendable {
        case media(URL)
        case refused(Reason)
    }

    public enum Reason: String, Equatable, Sendable {
        /// The input is not a well-formed transfer.it /t/<id> link.
        case notSharePage
        /// The transport failed, or the page did not answer 200.
        case fetchFailed
        /// The page is larger than the byte cap; a share page that big is not one.
        case pageTooLarge
        /// The page carried no media URL we are willing to return.
        case noMediaURL
        /// The page named a media URL that is not https, or carries userinfo.
        case mediaNotHTTPS
        /// A supplied chain probe ended on a host the page did not name.
        case chainLeftNamedHost
    }

    public static let shareHost = "transfer.it"
    /// A share page is a small HTML document. Anything past this is refused unread.
    public static let maxPageBytes = 2 * 1024 * 1024

    static let mediaExtensions: Set<String> = [
        "mp4", "mkv", "mov", "m4v", "webm", "avi", "m4a", "mp3", "flac", "wav", "aac", "opus",
    ]

    // MARK: - entry points

    /// Resolve a share link as the user pastes it.
    public static func resolve(_ link: String,
                               fetch: (URL) async throws -> (Int, Data),
                               probeChain: ((URL) async throws -> [URL])? = nil) async -> Outcome {
        guard shareID(of: link) != nil, let pageURL = URL(string: link) else {
            return .refused(.notSharePage)
        }
        return await resolve(pageURL: pageURL, fetch: fetch, probeChain: probeChain)
    }

    /// Resolve an already-parsed page URL. Separate so a test can point the transport at a
    /// local server without pretending that server is transfer.it.
    public static func resolve(pageURL: URL,
                               fetch: (URL) async throws -> (Int, Data),
                               probeChain: ((URL) async throws -> [URL])? = nil) async -> Outcome {
        let status: Int
        let body: Data
        do {
            (status, body) = try await fetch(pageURL)
        } catch {
            return .refused(.fetchFailed)
        }
        guard status == 200 else { return .refused(.fetchFailed) }
        guard body.count <= maxPageBytes else { return .refused(.pageTooLarge) }
        guard let html = String(data: body, encoding: .utf8) else { return .refused(.noMediaURL) }
        guard let named = classify(html) else { return .refused(.noMediaURL) }
        guard admittedNamed(named) else { return .refused(.mediaNotHTTPS) }
        if let probeChain {
            let chain: [URL]
            do {
                chain = try await probeChain(named)
            } catch {
                return .refused(.fetchFailed)
            }
            guard let last = chain.last, let namedHost = named.host?.lowercased() else {
                return .refused(.chainLeftNamedHost)
            }
            let finalHost = last.host?.lowercased() ?? ""
            let onNamed = finalHost == namedHost || finalHost.hasSuffix("." + namedHost)
            guard onNamed else { return .refused(.chainLeftNamedHost) }
        }
        return .media(named)
    }

    /// Default transport: one GET, 200 only, body capped at maxPageBytes + 1 so an oversized
    /// page is visible as such instead of being silently truncated into a parse failure.
    public static func liveFetch(_ url: URL, timeout: TimeInterval = 15) async throws -> (Int, Data) {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        request.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if data.count > maxPageBytes { return (status, data.prefix(maxPageBytes + 1)) }
        return (status, data)
    }

    // MARK: - shape

    /// The share id of a well-formed link, mirroring the shape OpenURLRouter enforces so the
    /// two cannot drift: https, host exactly transfer.it, no userinfo/port/query/fragment,
    /// path /t/<id> with an id of letters, digits, '-' or '_'.
    public static func shareID(of url: String) -> String? {
        guard let parsed = URLComponents(string: url),
              parsed.scheme?.lowercased() == "https",
              parsed.host?.lowercased() == shareHost,
              parsed.user == nil, parsed.password == nil, parsed.port == nil,
              parsed.query == nil, parsed.fragment == nil,
              parsed.percentEncodedPath == parsed.path else { return nil }
        let parts = parsed.path.split(separator: "/", omittingEmptySubsequences: true)
        guard parts.count == 2, parts[0] == "t" else { return nil }
        let id = String(parts[1])
        guard !id.isEmpty,
              id.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0)
                                   || (48...57).contains($0) || $0 == 45 || $0 == 95 }) else { return nil }
        guard parsed.path == "/t/" + id || parsed.path == "/t/" + id + "/" else { return nil }
        return id
    }

    // MARK: - extraction

    /// The first media URL the page offers: og:video/og:audio, then a JSON url/download field,
    /// then an anchor whose path carries a media extension. Pure.
    public static func classify(_ html: String) -> URL? {
        for candidate in metaContent(html, properties: ["og:video", "og:video:url", "og:video:secure_url",
                                                        "og:audio", "og:audio:url", "og:audio:secure_url"]) {
            if let url = normalized(candidate) { return url }
        }
        for candidate in jsonStringValues(html, keys: ["download_url", "downloadUrl", "url", "file", "media_url"]) {
            if let url = normalized(candidate) { return url }
        }
        for candidate in anchorHrefs(html) where hasMediaExtension(candidate) {
            if let url = normalized(candidate) { return url }
        }
        return nil
    }

    /// https, no userinfo. The host is NOT constrained to transfer.it: the CDN the page names
    /// is the media host, and the chain check is what bounds where it may end.
    static func admittedNamed(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https" else { return false }
        guard url.host?.isEmpty == false else { return false }
        return url.user == nil && url.password == nil
    }

    static func hasMediaExtension(_ raw: String) -> Bool {
        guard let url = URL(string: raw) else { return false }
        let ext = (url.path as NSString).pathExtension.lowercased()
        return mediaExtensions.contains(ext)
    }

    static func normalized(_ raw: String) -> URL? {
        let unescaped = raw
            .replacingOccurrences(of: "\\/", with: "/")
            .replacingOccurrences(of: "&amp;", with: "&")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !unescaped.isEmpty, let url = URL(string: unescaped), url.scheme != nil else { return nil }
        return url
    }

    // MARK: - small literal scanners

    static func metaContent(_ html: String, properties: [String]) -> [String] {
        var found: [String] = []
        for tag in tags(html, named: "meta") {
            guard let property = attribute(tag, "property") ?? attribute(tag, "name") else { continue }
            guard properties.contains(property.lowercased()) else { continue }
            if let content = attribute(tag, "content") { found.append(content) }
        }
        return found
    }

    static func jsonStringValues(_ html: String, keys: [String]) -> [String] {
        var found: [String] = []
        for key in keys {
            let marker = "\"" + key + "\""
            var searchRange = html.startIndex..<html.endIndex
            while let r = html.range(of: marker, range: searchRange) {
                var i = r.upperBound
                while i < html.endIndex, html[i] == " " { i = html.index(after: i) }
                guard i < html.endIndex, html[i] == ":" else { searchRange = r.upperBound..<html.endIndex; continue }
                i = html.index(after: i)
                while i < html.endIndex, html[i] == " " { i = html.index(after: i) }
                guard i < html.endIndex, html[i] == "\"" else { searchRange = r.upperBound..<html.endIndex; continue }
                let valueStart = html.index(after: i)
                var j = valueStart
                var escaped = false
                while j < html.endIndex {
                    let c = html[j]
                    if escaped { escaped = false }
                    else if c == "\\" { escaped = true }
                    else if c == "\"" { break }
                    j = html.index(after: j)
                }
                if valueStart <= j { found.append(String(html[valueStart..<j])) }
                searchRange = j < html.endIndex ? html.index(after: j)..<html.endIndex : html.endIndex..<html.endIndex
                if searchRange.isEmpty { break }
            }
        }
        return found
    }

    static func anchorHrefs(_ html: String) -> [String] {
        tags(html, named: "a").compactMap { attribute($0, "href") }
    }

    static func tags(_ html: String, named name: String) -> [String] {
        var out: [String] = []
        let lower = html.lowercased()
        var idx = lower.startIndex
        let open = "<" + name
        while let r = lower.range(of: open, range: idx..<lower.endIndex) {
            guard let end = html[r.lowerBound...].firstIndex(of: ">") else { break }
            out.append(String(html[r.lowerBound...end]))
            idx = html.index(after: end)
            if idx >= lower.endIndex { break }
        }
        return out
    }

    static func attribute(_ tag: String, _ name: String) -> String? {
        let lower = tag.lowercased()
        var idx = lower.startIndex
        while let r = lower.range(of: name, range: idx..<lower.endIndex) {
            var i = r.upperBound
            while i < lower.endIndex, lower[i] == " " { i = lower.index(after: i) }
            guard i < lower.endIndex, lower[i] == "=" else { idx = r.upperBound; continue }
            i = lower.index(after: i)
            while i < lower.endIndex, lower[i] == " " { i = lower.index(after: i) }
            guard i < lower.endIndex, lower[i] == "\"" || lower[i] == "'" else { idx = r.upperBound; continue }
            let quote = lower[i]
            let valueStart = lower.index(after: i)
            guard let close = lower[valueStart...].firstIndex(of: quote) else { return nil }
            return String(tag[valueStart..<close])
        }
        return nil
    }
}
