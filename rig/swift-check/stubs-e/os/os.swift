// os: imported by Sources/gor/Core/Diag.swift. On Linux there is no such module, so this one declares the
// surface the tree uses and nothing else, in the stub set's rule: a declaration here proves a signature, not
// Apple's behaviour.
//
// Established by: Apple's os module. `Logger(subsystem:category:)` is a struct whose level methods take an
// OSLogMessage built by string interpolation, and the interpolation carries a `privacy:` parameter
// (`logger.error("\(line, privacy: .public)")`). OSLogPrivacy's cases are `public`, `private`, `sensitive`,
// `mask` and `hash`. os_log and os_signpost are the C entry points the same module exports; the tree does not
// call them today and they are declared so the module name is not a lie - each one is a declaration-only gap,
// never a measured pass.
//
// What stays a gap: nothing here says a log line is emitted, filtered, persisted, or that its privacy
// annotation redacts anything. The rig measures types only.
import Foundation

// MARK: - Privacy

public struct OSLogPrivacy: Equatable, Sendable {
    public static let `public` = OSLogPrivacy()
    public static let `private` = OSLogPrivacy()
    public static let sensitive = OSLogPrivacy()
    public static let mask = OSLogPrivacy()
    public static let hash = OSLogPrivacy()
    public init() {}
}

// MARK: - Message

/// The type a Logger level method takes. The interpolation accepts any value with a `privacy:` annotation,
/// which is the shape `"\(line, privacy: .public)"` needs; the value is rendered with String(describing:), so a
/// caller's formatting is not what is measured here.
public struct OSLogMessage: ExpressibleByStringLiteral, ExpressibleByStringInterpolation, Sendable {
    public let text: String
    public init(stringLiteral value: String) { self.text = value }
    public init(stringInterpolation: StringInterpolation) { self.text = stringInterpolation.text }
    public init(_ value: String) { self.text = value }

    public struct StringInterpolation: StringInterpolationProtocol {
        public var text: String
        public init(literalCapacity: Int, interpolationCount: Int) {
            text = ""
            text.reserveCapacity(literalCapacity)
        }
        public mutating func appendLiteral(_ literal: String) { text += literal }
        public mutating func appendInterpolation(_ value: Any, privacy: OSLogPrivacy = .private) {
            text += String(describing: value)
        }
        public mutating func appendInterpolation(_ value: Any) { text += String(describing: value) }
        public mutating func appendInterpolation(privacy: OSLogPrivacy) {}
    }
}

// MARK: - Type and log handle

public struct OSLogType: Equatable, Sendable {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    public static let `default` = OSLogType(rawValue: 0)
    public static let info = OSLogType(rawValue: 1)
    public static let debug = OSLogType(rawValue: 2)
    public static let error = OSLogType(rawValue: 16)
    public static let fault = OSLogType(rawValue: 17)
}

public final class OSLog {
    public init(subsystem: String, category: String) {}
}

// MARK: - Logger

public struct Logger {
    public init() {}
    public init(subsystem: String, category: String) {}

    public func log(_ message: OSLogMessage) {}
    public func log(level: OSLogType, _ message: OSLogMessage) {}
    public func trace(_ message: OSLogMessage) {}
    public func debug(_ message: OSLogMessage) {}
    public func info(_ message: OSLogMessage) {}
    public func notice(_ message: OSLogMessage) {}
    public func warning(_ message: OSLogMessage) {}
    public func error(_ message: OSLogMessage) {}
    public func critical(_ message: OSLogMessage) {}
    public func fault(_ message: OSLogMessage) {}
    public func isEnabled(_ level: OSLogType) -> Bool { false }
}

// MARK: - C entry points (declaration only; the tree does not call them today)

public func os_log(_ message: OSLogMessage, dso: UnsafeRawPointer, log: OSLog, type: OSLogType) {}
public func os_log(_ message: OSLogMessage, log: OSLog, type: OSLogType) {}

public struct OSSignpostID: Equatable, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let invalid = OSSignpostID(rawValue: 0)
    public static func makeUnique() -> OSSignpostID { OSSignpostID(rawValue: 0) }
    public init(log: OSLog) { rawValue = 0 }
}

public struct OSSignposter {
    public init() {}
    public init(logger: Logger) {}
    public init(subsystem: String, category: String) {}
    public func beginInterval(_ name: StaticString) -> OSSignpostID { OSSignpostID.invalid }
    public func endInterval(_ name: StaticString, _ id: OSSignpostID) {}
    public func beginInterval(_ name: StaticString, id: OSSignpostID) {}
    public func endInterval(_ name: StaticString, id: OSSignpostID) {}
}
