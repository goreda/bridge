// SwiftUI: the declaration surface a SwiftUI view needs to typecheck (View, ViewBuilder, State,
// Binding and the basic modifiers).
//
// SOURCE OF EVERY SIGNATURE: SwiftUI's documented API. No file in the gor app target imports SwiftUI
// today (the app is AppKit); the module exists so an import resolves and a view body types rather
// than reporting a missing module. Bodies are empty.
@_exported import Foundation
@_exported import CoreGraphics

public protocol View {
    associatedtype Body: View
    @ViewBuilder var body: Body { get }
}

public struct EmptyView: View {
    public init() {}
    public var body: Never { fatalError("shim: not compiled on Linux") }
}

extension Never: View {
    public var body: Never { fatalError("shim: not compiled on Linux") }
}

@resultBuilder
public struct ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C: View>(_ content: C) -> C { content }
    public static func buildBlock<C0: View, C1: View>(_ c0: C0, _ c1: C1) -> TupleView<(C0, C1)> { TupleView((c0, c1)) }
    public static func buildEither<TrueContent: View, FalseContent: View>(first: TrueContent) -> _ConditionalContent<TrueContent, FalseContent> { _ConditionalContent() }
    public static func buildEither<TrueContent: View, FalseContent: View>(second: FalseContent) -> _ConditionalContent<TrueContent, FalseContent> { _ConditionalContent() }
    public static func buildIf<C: View>(_ content: C?) -> C? { content }
}

public struct TupleView<T>: View {
    public var value: T
    public init(_ value: T) { self.value = value }
    public var body: Never { fatalError("shim: not compiled on Linux") }
}

public struct _ConditionalContent<TrueContent: View, FalseContent: View>: View {
    public init() {}
    public var body: Never { fatalError("shim: not compiled on Linux") }
}

@propertyWrapper
public struct State<Value> {
    public init(wrappedValue value: Value) { self.wrappedValue = value }
    public var wrappedValue: Value
    public var projectedValue: Binding<Value> { fatalError("shim: not compiled on Linux") }
}

@propertyWrapper
public struct Binding<Value> {
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) { self.get = get; self.set = set }
    private let get: () -> Value
    private let set: (Value) -> Void
    public var wrappedValue: Value {
        get { get() }
        nonmutating set { set(newValue) }
    }
    public var projectedValue: Binding<Value> { self }
}

public struct Color: Hashable {
    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public init(white: Double, opacity: Double = 1) {}
    public static let clear = Color(white: 0, opacity: 0)
    public static let black = Color(white: 0)
    public static let white = Color(white: 1)
}

public struct Text: View {
    public init(_ content: String) {}
    public var body: Never { fatalError("shim: not compiled on Linux") }
}

extension View {
    public func padding(_ length: CGFloat = 0) -> some View { self }
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func opacity(_ opacity: Double) -> some View { self }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
}

public struct Alignment: Hashable {
    public static let center = Alignment()
    public static let leading = Alignment()
    public static let trailing = Alignment()
}
