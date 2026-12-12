import Foundation

/// Where the HUD witness's golden came from, as a value.
///
/// The golden declares its own provenance in a header string of the shape
/// `photon-hud.lua SHA256 <64 hex> (<n> lines)`. That sentence is the only record of the script
/// revision the vectors were produced from, so it is parsed here rather than read by eye: a claim a
/// reader has to re-parse is a claim that drifts.
public struct HUDGoldenSource: Equatable, Sendable {
    public let fileName: String
    public let sha256: String
    public let lineCount: Int

    public init(fileName: String, sha256: String, lineCount: Int) {
        self.fileName = fileName
        self.sha256 = sha256
        self.lineCount = lineCount
    }
}

/// A declaration that does not parse is refused with the part that failed, never defaulted.
public enum HUDGoldenSourceRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case notDeclared(String)
    case badSHA256(String)
    case badLineCount(String)
    case fileNameCarriesPath(String)
    case noRoot

    public var description: String {
        switch self {
        case .notDeclared(let text):
            return "hud golden source declaration does not parse: \(text)"
        case .badSHA256(let text):
            return "hud golden source sha256 is not 64 hex characters: \(text)"
        case .badLineCount(let text):
            return "hud golden source line count is not a positive integer: \(text)"
        case .fileNameCarriesPath(let text):
            return "hud golden source file name carries a path separator: \(text)"
        case .noRoot:
            return "hud golden source: no repository root to search from"
        }
    }
}

public let hudGoldenHarnessDocumentedPath = "Sources/hud-state-tests/lua-harness.lua"

private func isHex64(_ text: String) -> Bool {
    guard text.count == 64 else { return false }
    return text.allSatisfy { $0.isHexDigit && ($0.isNumber || $0.isLowercase || $0.isUppercase) }
}

/// Parse `"<file> SHA256 <64 hex> (<n> lines)"`. Anything else is a typed refusal.
public func parseHUDGoldenSource(_ declaration: String) -> Result<HUDGoldenSource, HUDGoldenSourceRefusal> {
    // The line count sits inside parentheses that carry their own space, so the split stops at four
    // fields: name, the SHA256 marker, the digest, and the parenthesised count as one remainder.
    let parts = declaration.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true).map(String.init)
    guard parts.count == 4, parts[1] == "SHA256" else {
        return .failure(.notDeclared(declaration))
    }
    let fileName = parts[0]
    guard !fileName.contains("/"), !fileName.isEmpty else {
        return .failure(.fileNameCarriesPath(fileName))
    }
    let sha = parts[2]
    guard isHex64(sha) else { return .failure(.badSHA256(sha)) }
    let countPart = parts[3]
    guard countPart.hasPrefix("("), countPart.hasSuffix("lines)") else {
        return .failure(.badLineCount(countPart))
    }
    let digits = countPart.dropFirst().dropLast("lines)".count).trimmingCharacters(in: .whitespaces)
    guard let lines = Int(digits), lines > 0 else { return .failure(.badLineCount(countPart)) }
    return .success(HUDGoldenSource(fileName: fileName, sha256: sha, lineCount: lines))
}

/// Where the source would be looked for, in the order it is looked for. A probe order that is written
/// down is a probe order that can be audited.
public func hudGoldenSourceSearchDirectories() -> [String] {
    ["Sources/hud-state-tests", "lua", "kits/hud", "archive/kits/hud", ""]
}

/// Find the declared script in the tree, or refuse naming every path that was tried, in order.
/// Only a path the probe accepted is returned, so a returned path is a readable path.
public func hudGoldenSourcePath(
    _ source: HUDGoldenSource,
    repoRoot: String?,
    searchDirectories: [String] = hudGoldenSourceSearchDirectories(),
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> Result<String, HUDGoldenSourceRefusal> {
    guard let root = repoRoot, !root.isEmpty else { return .failure(.noRoot) }
    let base = root.hasSuffix("/") ? String(root.dropLast()) : root
    var searched: [String] = []
    for directory in searchDirectories {
        let path = directory.isEmpty ? base + "/" + source.fileName : base + "/" + directory + "/" + source.fileName
        searched.append(path)
        if isReadable(path) { return .success(path) }
    }
    return .failure(.notDeclared("not carried; tried: " + searched.joined(separator: ", ")))
}

/// Is the harness the golden's derivation names actually in the tree? On the shipped tree it is, which is
/// why the missing piece is the script and not the runner.
public func hudGoldenHarnessIsCarried(
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> Bool {
    guard let root = repoRoot, !root.isEmpty else { return false }
    let base = root.hasSuffix("/") ? String(root.dropLast()) : root
    return isReadable(base + "/" + hudGoldenHarnessDocumentedPath)
}
