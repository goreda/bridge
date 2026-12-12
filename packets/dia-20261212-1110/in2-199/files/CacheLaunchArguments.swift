// CacheParity: the LAUNCH cache argument cluster, rendered from a policy.
// Rows: LAUNCH-cache, LAUNCH-cache-secs, LAUNCH-cache-pause-initial.
//
// The policy table is the inbound side: it reads gor's pinned launch surface
// (CacheTuningPolicy.swift header, --cache=yes --cache-secs=8
// --cache-pause-initial=no). This file is the outbound side gor's
// AppDelegate builds by hand today: the launch argument list rendered from the
// policy, so the three rows stop being literals in the app.
//
// Scope is the three launch rows and nothing else. cache-pause,
// cache-pause-wait, cache-on-disk and the demuxer windows are NOT launch
// arguments in gor (they are set per source at runtime, or left at mpv's
// default), so this builder does not invent flags for them.
//
// Fail-closed in both directions: a policy that does not carry a usable
// seconds value renders nothing to guess at, and the parser refuses a
// malformed or missing flag with a typed case naming the flag and the value
// rather than defaulting to the launch baseline.
import Foundation

/// The three LAUNCH cache values as one value, and their rendered form.
public struct CacheLaunchArguments: Equatable, Sendable {
    /// mpv --cache (row LAUNCH-cache).
    public let cache: Bool
    /// mpv --cache-secs (row LAUNCH-cache-secs).
    public let cacheSecs: Double
    /// mpv --cache-pause-initial (row LAUNCH-cache-pause-initial).
    public let cachePauseInitial: Bool

    public init(cache: Bool, cacheSecs: Double, cachePauseInitial: Bool) {
        self.cache = cache
        self.cacheSecs = cacheSecs
        self.cachePauseInitial = cachePauseInitial
    }

    public static let cacheFlag = "cache"
    public static let cacheSecsFlag = "cache-secs"
    public static let cachePauseInitialFlag = "cache-pause-initial"

    /// The argument list in gor's pinned cluster order: --cache, --cache-secs,
    /// --cache-pause-initial. An integral seconds value renders without a
    /// trailing ".0", because the pinned rows read `--cache-secs=8`, not `8.0`.
    public var rendered: [String] {
        ["--\(Self.cacheFlag)=\(cache ? "yes" : "no")",
         "--\(Self.cacheSecsFlag)=\(Self.secondsText(cacheSecs))",
         "--\(Self.cachePauseInitialFlag)=\(cachePauseInitial ? "yes" : "no")"]
    }

    static func secondsText(_ value: Double) -> String {
        if value == value.rounded(), value.magnitude < 1e18 {
            return String(Int(value))
        }
        return String(value)
    }
}

/// Typed refusals for the parse direction.
public enum CacheLaunchArgumentRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// A required launch flag is not in the argument list. Fail-closed: the
    /// launch baseline is not silently substituted for a flag nobody passed.
    case missingFlag(flag: String)
    /// A flag that takes yes/no carried something else.
    case notABoolean(flag: String, reported: String)
    /// --cache-secs carried a value that is not a finite, non-negative number.
    case notASeconds(flag: String, reported: String)

    public var description: String {
        switch self {
        case .missingFlag(let flag):
            return "launch argument --\(flag) is missing"
        case .notABoolean(let flag, let reported):
            return "launch argument --\(flag) is not a boolean: \(reported)"
        case .notASeconds(let flag, let reported):
            return "launch argument --\(flag) is not a non-negative number of seconds: \(reported)"
        }
    }
}

/// Renders the LAUNCH cache cluster from a policy. Total: every value the
/// policy's validated initialiser accepts has a rendering.
public func launchCacheArguments(for policy: CacheTuningPolicy) -> CacheLaunchArguments {
    CacheLaunchArguments(cache: policy.cacheEnabled,
                         cacheSecs: policy.cacheSecs,
                         cachePauseInitial: policy.cachePauseInitial)
}

/// Reads the LAUNCH cache cluster back out of a full launch argument list.
/// Unrelated flags are ignored; the three cache flags are required, and a
/// value that does not parse is a typed refusal. `parse(render(p))` is `p` for
/// the three fields.
public func parseLaunchCacheArguments(_ arguments: [String]) -> Result<CacheLaunchArguments, CacheLaunchArgumentRefusal> {
    var cache: Bool?
    var secs: Double?
    var pauseInitial: Bool?
    for argument in arguments {
        guard argument.hasPrefix("--"), let equals = argument.firstIndex(of: "=") else { continue }
        let flagStart = argument.index(argument.startIndex, offsetBy: 2)
        guard flagStart <= equals else { continue }
        let flag = String(argument[flagStart..<equals])
        let value = String(argument[argument.index(after: equals)...])
        switch flag {
        case CacheLaunchArguments.cacheFlag:
            guard let parsed = booleanText(value) else {
                return .failure(.notABoolean(flag: flag, reported: value))
            }
            cache = parsed
        case CacheLaunchArguments.cacheSecsFlag:
            guard let parsed = Double(value), parsed.isFinite, parsed >= 0 else {
                return .failure(.notASeconds(flag: flag, reported: value))
            }
            secs = parsed
        case CacheLaunchArguments.cachePauseInitialFlag:
            guard let parsed = booleanText(value) else {
                return .failure(.notABoolean(flag: flag, reported: value))
            }
            pauseInitial = parsed
        default:
            continue
        }
    }
    guard let cache else { return .failure(.missingFlag(flag: CacheLaunchArguments.cacheFlag)) }
    guard let secs else { return .failure(.missingFlag(flag: CacheLaunchArguments.cacheSecsFlag)) }
    guard let pauseInitial else {
        return .failure(.missingFlag(flag: CacheLaunchArguments.cachePauseInitialFlag))
    }
    return .success(CacheLaunchArguments(cache: cache, cacheSecs: secs, cachePauseInitial: pauseInitial))
}

func booleanText(_ value: String) -> Bool? {
    switch value {
    case "yes", "true", "1": return true
    case "no", "false", "0": return false
    default: return nil
    }
}
