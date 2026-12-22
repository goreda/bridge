import Foundation

/// Row GORAV-SUBTITLE-COLOUR (1ns): the override colour parser in `ASSParser`.
/// A colour that cannot be read is a typed refusal that names its cause, never
/// a bare `nil` that reads the same as "this line carried no colour".
public enum ColourRefusal: Equatable {
    /// No `&H` prefix: this is not an override colour at all.
    case notOverrideColour
    /// The payload is not 6 (`&HBBGGRR`) or 8 (`&HAABBGGRR`) digits.
    case wrongLength(Int)
    /// The payload has a character that is not a hex digit.
    case notHexadecimal
}

public enum ColourOutcome: Equatable {
    case argb(UInt32)
    case refused(ColourRefusal)
}

public enum ASSColour {
    /// "&HAABBGGRR" (8 hex digits) or "&HBBGGRR" (6) -> AARRGGBB, or the refusal that names why not.
    static func parseColourOutcome(_ s: String) -> ColourOutcome {
        var t = s.trimmingCharacters(in: .whitespaces)
        guard t.lowercased().hasPrefix("&h") else { return .refused(.notOverrideColour) }
        t = String(t.dropFirst(2))
        // Exactly 6 (&HBBGGRR) or 8 (&HAABBGGRR) hex digits; any other length
        // refuses instead of misdecoding positionally.
        guard t.count == 6 || t.count == 8 else { return .refused(.wrongLength(t.count)) }
        guard t.allSatisfy({ $0.isHexDigit }), let v = UInt32(t, radix: 16) else { return .refused(.notHexadecimal) }
        let aa: UInt32 = t.count <= 6 ? 0 : (v >> 24) & 0xff
        let bb = (v >> 16) & 0xff
        let gg = (v >> 8) & 0xff
        let rr = v & 0xff
        return .argb((aa << 24) | (rr << 16) | (gg << 8) | bb)
    }

    /// The shipped read, unchanged: a value for an accepted colour, nil for every refusal.
    static func parseColour(_ s: String) -> UInt32? {
        if case .argb(let v) = parseColourOutcome(s) { return v }
        return nil
    }
}
