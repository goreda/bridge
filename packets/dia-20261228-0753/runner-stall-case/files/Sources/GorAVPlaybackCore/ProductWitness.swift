import Foundation

/// A file the product is expected to carry, and the card that introduces it.
public struct ProductFileExpectation: Sendable, Equatable {
    public var path: String
    public var card: String
    public init(path: String, card: String) {
        self.path = path; self.card = card
    }
}

/// The answer to "does the product carry this file", as a value.
///
/// `.missing` carries a message that names the file and the card, because a
/// witness that only says "failed" leaves the next reader to find out which
/// file and which card by hand.
public enum ProductFileState: Sendable, Equatable {
    case present(path: String)
    case missing(message: String)
    case noRoot
}

/// Presence first, symbol later.
///
/// A check that calls a symbol the product does not carry does not go red: it
/// stops the target compiling, and every other check in that target goes
/// silent with it. This measures whether the file is there, answers as a value,
/// throws nothing, and keeps the target building in both worlds. The symbol
/// check belongs to the card that lands after the file is in the product.
public enum ProductWitness {
    /// The last path component, for the message: the reader wants the file
    /// name, not the whole repo-relative path.
    public static func fileName(_ path: String) -> String {
        let trimmed = path.hasSuffix("/") ? String(path.dropLast()) : path
        return trimmed.split(separator: "/").last.map(String.init) ?? trimmed
    }

    public static func missingMessage(_ expectation: ProductFileExpectation) -> String {
        "missing: \(fileName(expectation.path)) (\(expectation.card) not in product)"
    }

    /// Joins root and path with exactly one separator, whatever the caller
    /// handed in. A trailing slash on the root must not double.
    static func joined(_ root: String, _ path: String) -> String {
        var base = root
        while base.count > 1 && base.hasSuffix("/") { base.removeLast() }
        var rel = path
        while rel.hasPrefix("/") { rel.removeFirst() }
        if base == "/" { return "/" + rel }
        return rel.isEmpty ? base : base + "/" + rel
    }

    public static func productFileState(_ expectation: ProductFileExpectation,
                                        repoRoot: String,
                                        isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }) -> ProductFileState {
        guard !repoRoot.isEmpty, isReadable(repoRoot) else { return .noRoot }
        let full = joined(repoRoot, expectation.path)
        guard full != repoRoot else { return .missing(message: missingMessage(expectation)) }
        return isReadable(full) ? .present(path: expectation.path) : .missing(message: missingMessage(expectation))
    }

    public static func productFileStates(_ expectations: [ProductFileExpectation],
                                         repoRoot: String,
                                         isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }) -> [ProductFileState] {
        expectations.map { productFileState($0, repoRoot: repoRoot, isReadable: isReadable) }
    }

    /// An empty list is not "all present": nothing was measured, so nothing is
    /// claimed.
    public static func productFilesAllPresent(_ expectations: [ProductFileExpectation],
                                              repoRoot: String,
                                              isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }) -> Bool {
        guard !expectations.isEmpty else { return false }
        return productFileStates(expectations, repoRoot: repoRoot, isReadable: isReadable).allSatisfy {
            if case .present = $0 { return true }
            return false
        }
    }
}
