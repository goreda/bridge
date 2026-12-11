import Foundation

/// 1ns-266 PROP-container-fps: the container rate as a typed unavailable, so
/// nothing fabricates a frame rate. The surface already carries the case -
/// containerFps = "container-fps" at ObservationSurface.swift:37 - and
/// nothing reads it. This file adds the reader only: pure function and
/// values, no player coupling, no observation registration, no shell code.
/// Until the demuxer stream frame rate is carried, the honest answer to a
/// missing value is .unavailable: never a fabricated 0, 0.0 or 24, because a
/// made-up rate is worse than no rate. Whether the demuxer carries the rate
/// at all is inherited from the architect table; FFmpegSoftwareDecoder.swift
/// and MediaInventory.swift are outside this export and are not re-checked
/// here. Carrying the demuxer stream rate is out of scope and is not
/// claimed. ObservationSurface.swift is not edited; the case exists.

/// The accepted reading. A property with no value is `.unavailable`: a fact
/// about the source, not a failure, and never a fabricated rate.
public enum ContainerFpsReading: Equatable, Sendable {
    /// No value was published for the property.
    case unavailable
    /// The container frame rate.
    case rate(Double)
}

/// The refused readings. Each refusal carries the value as reported so the
/// caller sees what the source claimed, and `description` names the field
/// and the value.
public enum ContainerFpsRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The string was empty or whitespace-only: not unavailable, a present
    /// value with nothing in it.
    case empty
    /// The string did not parse as a number, carried as passed.
    case notANumber(reported: String)
    /// The value parsed but is not finite, carried as reported.
    case notFinite(reported: String)
    /// The value is zero or below: a rate of zero describes no frames at
    /// all, so it is refused rather than reported.
    case nonPositive(reported: String)
    /// The value is a shape a rate can never be; a bool is never read as 1
    /// or 0.
    case wrongShape(ObservationValue)

    public var description: String {
        switch self {
        case .empty:
            return "container-fps: empty string"
        case .notANumber(let reported):
            return "container-fps: not a number: \(reported)"
        case .notFinite(let reported):
            return "container-fps: not finite: \(reported)"
        case .nonPositive(let reported):
            return "container-fps: non-positive rate: \(reported)"
        case .wrongShape(let value):
            return "container-fps: wrong shape: \(value)"
        }
    }
}

/// Reads the container frame rate off a property value. `.none` is
/// `.success(.unavailable)`. A double or int is read directly; a string is
/// trimmed first, then parsed, with empty or whitespace-only refused as
/// `.empty` and an unparsable string as `.notANumber` carrying the string as
/// passed. The checks run parse, then finite, then positive, because
/// Double("nan") parses: a non-finite value is `.notFinite`, zero or below
/// is `.nonPositive`, and `.bool` and `.stringDict` are `.wrongShape`, never
/// coerced.
public func containerFpsReading(_ value: ObservationValue) -> Result<ContainerFpsReading, ContainerFpsRefusal> {
    switch value {
    case .none:
        return .success(.unavailable)
    case .double(let x):
        guard x.isFinite else {
            return .failure(.notFinite(reported: String(x)))
        }
        guard x > 0 else {
            return .failure(.nonPositive(reported: String(x)))
        }
        return .success(.rate(x))
    case .int(let n):
        guard n > 0 else {
            return .failure(.nonPositive(reported: String(n)))
        }
        return .success(.rate(Double(n)))
    case .string(let s):
        let trimmed = s.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            return .failure(.empty)
        }
        guard let parsed = Double(trimmed) else {
            return .failure(.notANumber(reported: s))
        }
        guard parsed.isFinite else {
            return .failure(.notFinite(reported: s))
        }
        guard parsed > 0 else {
            return .failure(.nonPositive(reported: s))
        }
        return .success(.rate(parsed))
    case .bool, .stringDict:
        return .failure(.wrongShape(value))
    }
}
