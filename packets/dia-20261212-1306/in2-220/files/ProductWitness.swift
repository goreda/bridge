import Foundation

/// A witness that can say "the product does not have this yet" without failing to compile.
///
/// A check that calls a symbol the product does not carry does not go red: **the target stops
/// compiling**, and every other check in that target goes silent with it. This type exists to avoid
/// that shape. It measures **presence** of the file a card introduces, and its message names the card,
/// so a red line reads `missing: DisplaySize.swift (in2-217 not in product)` instead of
/// `error: cannot find 'displaySize' in scope`.
///
/// The symbol-level check belongs to the card that lands after the file is in the product; this one
/// stays useful before and after.
public struct ProductFileExpectation: Equatable, Sendable {
    public let path: String
    public let card: String

    public init(path: String, card: String) {
        self.path = path
        self.card = card
    }
}

public enum ProductFileState: Equatable, Sendable, CustomStringConvertible {
    case present(path: String)
    case missing(message: String)
    case noRoot

    public var description: String {
        switch self {
        case .present(let path):
            return "present: \(path)"
        case .missing(let message):
            return message
        case .noRoot:
            return "no repository root to measure from"
        }
    }
}

/// Measure one expectation. Only a probe that accepted the path is called present.
public func productFileState(
    _ expectation: ProductFileExpectation,
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> ProductFileState {
    guard let root = repoRoot, !root.isEmpty else { return .noRoot }
    let base = root.hasSuffix("/") ? String(root.dropLast()) : root
    let full = base + "/" + expectation.path
    if isReadable(full) { return .present(path: full) }
    let name = expectation.path.split(separator: "/").last.map(String.init) ?? expectation.path
    return .missing(message: "missing: \(name) (\(expectation.card) not in product)")
}

/// Measure a list in order. A caller prints the missing ones and keeps running: nothing here throws and
/// nothing here stops the target, which is the whole point.
public func productFileStates(
    _ expectations: [ProductFileExpectation],
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> [ProductFileState] {
    expectations.map { productFileState($0, repoRoot: repoRoot, isReadable: isReadable) }
}

/// True only when every expectation is present. An empty list is false: nothing measured is not "all present".
public func productFilesAllPresent(
    _ expectations: [ProductFileExpectation],
    repoRoot: String?,
    isReadable: (String) -> Bool = { FileManager.default.isReadableFile(atPath: $0) }
) -> Bool {
    guard !expectations.isEmpty else { return false }
    return productFileStates(expectations, repoRoot: repoRoot, isReadable: isReadable).allSatisfy {
        if case .present = $0 { return true }
        return false
    }
}
