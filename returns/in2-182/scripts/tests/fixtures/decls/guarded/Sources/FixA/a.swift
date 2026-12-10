#if os(macOS)
public struct FixGuarded {
    public let mac: Int
}
#else
public struct FixGuarded {
    public let other: Int
}
#endif
