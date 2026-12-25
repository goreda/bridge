// CryptoKit: the declarations the tree's call sites require.
//
// SOURCE OF EVERY SIGNATURE. Apple's CryptoKit documentation: SHA256 (struct, Digest typealias,
// init(), update(bufferPointer:), finalize(), byteCount, blockByteCount), SHA256Digest (struct,
// conforms to Digest), Digest (protocol: Sequence of UInt8, Hashable, CustomStringConvertible), and
// HashFunction.hash<D>(data: D) -> Self.Digest where D : DataProtocol.
// This proves signatures and types. It says nothing about what CryptoKit computes: no digest byte
// is produced here.

@_exported import Foundation

public protocol Digest: Sequence, Hashable, CustomStringConvertible where Element == UInt8 {}

public struct SHA256Digest: Digest {
    public typealias Element = UInt8
    public init() {}
    public static var byteCount: Int { 32 }
    public var description: String { "" }
    public func makeIterator() -> Array<UInt8>.Iterator { [UInt8]().makeIterator() }
}

public struct SHA256 {
    public typealias Digest = SHA256Digest
    public init() {}
    public static var byteCount: Int { 32 }
    public static var blockByteCount: Int { 64 }
    public static func hash<D: DataProtocol>(data: D) -> SHA256Digest { SHA256Digest() }
    // Established by: CryptoKit's HashFunction - update<D: DataProtocol>(data: D) and
    // update(bufferPointer: UnsafeRawBufferPointer); both are entry points of the same hash.
    public mutating func update<D: DataProtocol>(data: D) {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) {}
    public func finalize() -> SHA256Digest { SHA256Digest() }
}

public struct SHA512Digest: Digest {
    public typealias Element = UInt8
    public init() {}
    public static var byteCount: Int { 64 }
    public var description: String { "" }
    public func makeIterator() -> Array<UInt8>.Iterator { [UInt8]().makeIterator() }
}

public struct SHA512 {
    public typealias Digest = SHA512Digest
    public init() {}
    public static var byteCount: Int { 64 }
    public static var blockByteCount: Int { 128 }
    public static func hash<D: DataProtocol>(data: D) -> SHA512Digest { SHA512Digest() }
    public mutating func update<D: DataProtocol>(data: D) {}
    public mutating func update(bufferPointer: UnsafeRawBufferPointer) {}
    public func finalize() -> SHA512Digest { SHA512Digest() }
}
