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
    readRate(value)
}

/// Reads the estimated vf rate off a property value. Exactly the same rules
/// and the same order as containerFpsReading - one shared path serves both
/// properties, so the two cannot drift.
public func estimatedVfFpsReading(_ value: ObservationValue) -> Result<ContainerFpsReading, ContainerFpsRefusal> {
    readRate(value)
}

/// The one rate path both rate properties read through.
private func readRate(_ value: ObservationValue) -> Result<ContainerFpsReading, ContainerFpsRefusal> {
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

/// 1ns-267 PROP-decoder-frame-drop-count: the drop count as a typed
/// unavailable, where zero is a value. A rate of zero is refused - it
/// describes no frames - but a count of zero is what a healthy decoder
/// reports, so it is .success(.count(0)), never a refusal. This card does
/// not read PumpStats: the pump's dropped count is not the decoder's, and
/// the decoder-level counter has no source in the export, so the reading
/// stays .unavailable until one exists. That is the honest answer, not a
/// placeholder.

/// The accepted reading. A property with no value is `.unavailable`: a fact
/// about the source, not a failure.
public enum FrameDropCountReading: Equatable, Sendable {
    /// No value was published for the property.
    case unavailable
    /// The decoder's dropped-frame count. Zero is a value: no frames
    /// dropped.
    case count(Int64)
}

/// The refused readings. `description` names the field and the value.
public enum FrameDropCountRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The string was empty or whitespace-only: not a count of zero, a
    /// present value with nothing in it.
    case empty
    /// The string did not parse as an integer, carried as passed.
    case notAnInteger(reported: String)
    /// The count is below zero: a drop count cannot be negative.
    case negative(reported: String)
    /// The value is a shape a count can never be; a 2.0 is never truncated
    /// into a count of 2.
    case wrongShape(ObservationValue)

    public var description: String {
        switch self {
        case .empty:
            return "decoder-frame-drop-count: empty string"
        case .notAnInteger(let reported):
            return "decoder-frame-drop-count: not an integer: \(reported)"
        case .negative(let reported):
            return "decoder-frame-drop-count: negative count: \(reported)"
        case .wrongShape(let value):
            return "decoder-frame-drop-count: wrong shape: \(value)"
        }
    }
}

/// Reads the decoder's dropped-frame count off a property value. `.none` is
/// `.success(.unavailable)`. An int reads directly: zero or above is
/// `.count`, below zero is `.negative`. A string is trimmed first; empty or
/// whitespace-only is `.empty`, an integer string reads as the count (or
/// `.negative` carrying the string as passed), anything else is
/// `.notAnInteger` as passed. `.double`, `.bool` and `.stringDict` are
/// `.wrongShape`: a double is never truncated into a count.
public func decoderFrameDropCountReading(_ value: ObservationValue) -> Result<FrameDropCountReading, FrameDropCountRefusal> {
    switch value {
    case .none:
        return .success(.unavailable)
    case .int(let n):
        guard n >= 0 else {
            return .failure(.negative(reported: String(n)))
        }
        return .success(.count(n))
    case .string(let s):
        let trimmed = s.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            return .failure(.empty)
        }
        guard let parsed = Int64(trimmed) else {
            return .failure(.notAnInteger(reported: s))
        }
        guard parsed >= 0 else {
            return .failure(.negative(reported: s))
        }
        return .success(.count(parsed))
    case .double, .bool, .stringDict:
        return .failure(.wrongShape(value))
    }
}
