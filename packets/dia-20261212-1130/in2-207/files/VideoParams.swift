// video-params: the five keys the product carries, and an absent key that stays
// absent instead of becoming an empty string.
// Row: OBS-F05.
//
// The product has no video-params dict anywhere (grep across the export: no
// `video-params`). The facts it does carry are scattered and shaped differently:
// FFmpegSoftwareDecoder.swift names the pixel format as a string at :2025 and the
// frame size at :2026, and reports the colour matrix as a NAME with the string
// "unspecified" when libavutil has none (:2154-2167); MediaInventory.swift carries
// the pixel aspect as `pixelAspect: Double?` :232. So a caller assembling the
// five keys itself gets two different conventions for "not known": a named
// "unspecified" string in one place and a nil in another, and a dict rendered
// from that ends up with `par=` empty or `colormatrix=` missing depending on who
// built it.
//
// This file types the dict: exactly five keys, a typed value per key, absent
// keys absent from the rendering, and NO empty string accepted as a value. The
// named value "unspecified" stays a value - it is libavutil saying it has no
// name - and is deliberately not the same as an absent key.
//
// Pure values only: no I/O, and neither reference file is edited.
import Foundation

/// The five keys the product carries for a video frame.
public enum VideoParamsKey: String, Equatable, Sendable, CaseIterable {
    case pixfmt
    case w
    case h
    case par
    case colormatrix
}

/// A key's value, typed by what the fact is.
public enum VideoParamsValue: Equatable, Sendable {
    case text(String)
    case integer(Int)
    case ratio(Double)

    /// The rendering of this value, as the dict publishes it.
    public var rendered: String {
        switch self {
        case .text(let text): return text
        case .integer(let value): return String(value)
        case .ratio(let value): return String(value)
        }
    }
}

/// The dict. Absent keys are absent: they are not stored, they do not render,
/// and they are listed by `absentKeys` so a caller can tell "not carried" from
/// "carried as nothing".
public struct VideoParams: Equatable, Sendable {
    private let storage: [VideoParamsKey: VideoParamsValue]

    /// nil when a provided value cannot be one: an empty text is not a value, a
    /// non-positive size is not a size, and a non-finite or non-positive ratio
    /// is not a ratio. A nil argument means the key is not carried.
    public init?(pixfmt: String? = nil, w: Int? = nil, h: Int? = nil,
                 par: Double? = nil, colormatrix: String? = nil) {
        var storage: [VideoParamsKey: VideoParamsValue] = [:]
        if let pixfmt {
            guard !pixfmt.isEmpty else { return nil }
            storage[.pixfmt] = .text(pixfmt)
        }
        if let w {
            guard w > 0 else { return nil }
            storage[.w] = .integer(w)
        }
        if let h {
            guard h > 0 else { return nil }
            storage[.h] = .integer(h)
        }
        if let par {
            guard par.isFinite, par > 0 else { return nil }
            storage[.par] = .ratio(par)
        }
        if let colormatrix {
            guard !colormatrix.isEmpty else { return nil }
            storage[.colormatrix] = .text(colormatrix)
        }
        self.storage = storage
    }

    /// The keys this dict carries, in declaration order.
    public var presentKeys: [VideoParamsKey] {
        VideoParamsKey.allCases.filter { storage[$0] != nil }
    }

    /// The keys it does not carry, in declaration order.
    public var absentKeys: [VideoParamsKey] {
        VideoParamsKey.allCases.filter { storage[$0] == nil }
    }

    public func value(for key: VideoParamsKey) -> VideoParamsValue? { storage[key] }

    /// The published dict: only the keys that are carried, each with a non-empty
    /// rendering.
    public var rendered: [String: String] {
        var out: [String: String] = [:]
        for key in presentKeys {
            guard let value = storage[key] else { continue }
            out[key.rawValue] = value.rendered
        }
        return out
    }
}
