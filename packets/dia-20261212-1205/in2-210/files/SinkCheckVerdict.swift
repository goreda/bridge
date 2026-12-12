// Sink check verdict: a pass means the body ran, and an excluded body is a
// not-run with the guard named - never a green.
// Row: SINK-VACUOUS-LINUX (refill r1, rank 3).
//
// The whole of Sources/GorAVMacShell/AudioUnitSink.swift sits inside one guard:
// line 1 is `#if canImport(AppKit) && canImport(CoreAudio)` and line 1587 is its
// `#endif`, 1,588 lines in total (blob c99229f0). On Linux that file compiles to
// nothing - and a check target that reports PASS for it is reporting a green on
// an empty file. The 2026-12-11 sweep row 132 for gorav-sink-check is exactly
// that: PASS with the body excluded.
//
// The user-visible harm is a green that means nothing: a reviewer reads "sink
// check PASS" and trusts the audio sink on a platform where not one line of it
// ran. This file types the distinction so the outcome cannot be mistaken: a pass
// requires that the body was compiled, and an excluded body produces a not-run
// that names the platform and the guard.
//
// Pure values only: no platform APIs, no I/O, Linux-buildable. The sink file is
// carried as reference and is not edited.
import Foundation

/// The platform a check ran on.
public enum BuildPlatform: String, Equatable, Sendable, CaseIterable {
    case linux
    case macOS
    case windows
}

/// Why a check did not run.
public enum SinkCheckSkipReason: Error, Equatable, Sendable, CustomStringConvertible {
    /// The whole body sat inside a platform guard, so nothing was compiled.
    case bodyExcluded(platform: BuildPlatform, guardText: String)

    public var description: String {
        switch self {
        case .bodyExcluded(let platform, let guardText):
            return "not run on \(platform.rawValue): the body is excluded by \(guardText), so nothing was compiled"
        }
    }
}

/// What a check may report. There is no case that says "pass without a body".
public enum SinkCheckOutcome: Equatable, Sendable {
    case pass
    case fail(failures: Int)
    case notRun(reason: SinkCheckSkipReason)

    /// True only when the body ran and nothing failed.
    public var isGreen: Bool {
        if case .pass = self { return true }
        return false
    }

    /// The reason, or nil when the check ran.
    public var skipReason: SinkCheckSkipReason? {
        if case .notRun(let reason) = self { return reason }
        return nil
    }
}

/// The guard the sink carries, quoted from its line 1.
public let audioSinkPlatformGuard = "#if canImport(AppKit) && canImport(CoreAudio)"

/// The verdict. An excluded body is a not-run whatever the failure count says -
/// failures measured against code that was never compiled are not measurements.
public func sinkCheckOutcome(platform: BuildPlatform,
                             bodyCompiled: Bool,
                             failures: Int) -> SinkCheckOutcome {
    guard bodyCompiled else {
        return .notRun(reason: .bodyExcluded(platform: platform, guardText: audioSinkPlatformGuard))
    }
    guard failures == 0 else { return .fail(failures: failures) }
    return .pass
}
