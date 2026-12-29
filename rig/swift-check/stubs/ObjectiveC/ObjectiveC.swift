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

// Established by: the Objective-C runtime's associated-object surface - the two functions and the
// association-policy enum below.
// Apple documents `objc_AssociationPolicy` as the enum carrying OBJC_ASSOCIATION_ASSIGN = 0,
// OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1, OBJC_ASSOCIATION_COPY_NONATOMIC = 3, OBJC_ASSOCIATION_RETAIN = 01401,
// OBJC_ASSOCIATION_COPY = 01403, and the two functions below. The bodies do nothing: this proves the call
// shape, not association behaviour, which no stub on Linux can provide.
public enum objc_AssociationPolicy: UInt {
    case OBJC_ASSOCIATION_ASSIGN = 0
    case OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1
    case OBJC_ASSOCIATION_COPY_NONATOMIC = 3
    case OBJC_ASSOCIATION_RETAIN = 769
    case OBJC_ASSOCIATION_COPY = 771
}

public func objc_setAssociatedObject(_ object: Any, _ key: UnsafeRawPointer, _ value: Any?, _ policy: objc_AssociationPolicy) {}
public func objc_getAssociatedObject(_ object: Any, _ key: UnsafeRawPointer) -> Any? { nil }
