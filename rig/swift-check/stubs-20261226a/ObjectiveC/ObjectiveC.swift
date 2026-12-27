// ObjectiveC: the one name the tree needs from this module on Linux, Selector.
//
// A real `#selector` expression cannot typecheck here at all - the Swift frontend
// refuses it without the Objective-C runtime ("Objective-C interoperability is
// disabled"), and that is a boundary no stub can move. This type exists so that
// declarations and `nil` actions still typecheck; a file that builds a selector
// stays blocked and is reported as objc-blocked, not as a stub gap.
@_exported import Foundation

public struct Selector: Hashable, ExpressibleByStringLiteral {
    public let name: String
    public init(_ name: String) { self.name = name }
    public init(stringLiteral value: String) { self.name = value }
}

/// `autoreleasepool` lives in the ObjectiveC module on a Mac. This rig carries an ObjectiveC module, so a
/// `#if canImport(ObjectiveC)` branch in the tree is live here and, without this function, every such branch
/// reports "cannot find 'autoreleasepool' in scope" - a gap in the stub set, not in the tree.
/// First input to gor-stubs-20261225a (2026-12-25), from: the torrent session's delegate declaration.
public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result {
    try body()
}
