import Foundation

/// The plan's codec and the codec the backend actually opened: two readings, two fields, never one value.
///
/// An export writes two lines that look alike. The plan line says which codec the run was planned with; the
/// encoder line is supposed to say which encoder was created. A row that prints the plan's name on both makes a
/// reader report a codec the run never opened, and no reader can tell: the two values are the same field
/// (in2-export-plan-encoder-01). This type holds them apart and answers RED, with the disagreeing field named,
/// when the setting and the opened encoder differ or the opened encoder is not in the provider's own list.
public struct ExportEncoderAttribution: Equatable, Sendable {

    /// Never a bare red: every red names the field that disagreed.
    public enum Verdict: Equatable, Sendable {
        case green
        case red([String])
    }

    /// What the plan named (the plan line's own field).
    public let planCodec: String
    /// What the backend opened, recorded where it opened the encoder. nil = no open reported a name.
    public let openedCodec: String?
    /// The provider's own encoder list from the receipt line ("x264", "x265", or both), when it could be read.
    public let receiptEncoders: [String]?
    /// True only for the one-value reading: the plan's name serving as both fields.
    public let mergedReading: Bool

    public init(planCodec: String, openedCodec: String?, receiptEncoders: [String]? = nil) {
        self.planCodec = planCodec
        self.openedCodec = openedCodec
        self.receiptEncoders = receiptEncoders
        self.mergedReading = false
    }

    private init(echo codec: String, receiptEncoders: [String]?) {
        self.planCodec = codec
        self.openedCodec = codec
        self.receiptEncoders = receiptEncoders
        self.mergedReading = true
    }

    /// The old row's shape, refused by name: one value printed as the plan's codec and as the created encoder's.
    /// It stays expressible so a caller that still has one value cannot pass it off as two readings: it answers RED.
    public static func planEcho(_ codec: String, receiptEncoders: [String]? = nil) -> ExportEncoderAttribution {
        ExportEncoderAttribution(echo: codec, receiptEncoders: receiptEncoders)
    }

    public var verdict: Verdict {
        if mergedReading {
            return .red(["merged_reading: one value (\(planCodec)) served as both plan_codec and opened_codec"])
        }
        guard let opened = openedCodec else {
            return .red(["opened_codec: not reported by the backend (the open did not run or did not record a name)"])
        }
        if Self.family(planCodec) != Self.family(opened) {
            return .red(["plan_codec=\(planCodec) opened_codec=\(opened): the plan's codec is not the encoder that opened"])
        }
        if let list = receiptEncoders, !list.map(Self.family).contains(Self.family(opened)) {
            return .red(["opened_codec=\(opened) receipt_encoders=\(list.joined(separator: "+")): the opened encoder is not in the provider's own list"])
        }
        return .green
    }

    /// The row this run prints: the two fields side by side and the verdict, so no reader has to infer one from the other.
    public var row: String {
        let opened = openedCodec.map { $0 } ?? "<not reported>"
        let receipt = receiptEncoders.map { $0.joined(separator: "+") } ?? "<not read>"
        switch verdict {
        case .green:
            return "plan_codec=\(planCodec) opened_codec=\(opened) receipt_encoders=\(receipt) verdict=GREEN"
        case .red(let reasons):
            return "plan_codec=\(planCodec) opened_codec=\(opened) receipt_encoders=\(receipt) verdict=RED reason=" + reasons.joined(separator: " | ")
        }
    }

    /// The provider names one encoder per family with or without the "lib" prefix (x265 / libx265); the plan may
    /// name a hardware encoder instead, which is a different family and a real disagreement.
    public static func family(_ name: String) -> String {
        var n = name.lowercased()
        if n.hasPrefix("lib") { n.removeFirst(3) }
        return n
    }

    /// The one expression for the encoder name an open resolves, shared by the plan and the open so the two cannot
    /// drift by being written twice. The C bridge looks the name up with avcodec_find_encoder_by_name.
    public static func openedName(codecRawValue: String, hardware: Bool) -> String {
        hardware ? "hevc_videotoolbox" : "lib" + codecRawValue
    }

    /// The receipt line's encoder list ("... | encoders x264+x265") as families; nil when the line does not carry one.
    public static func encoderList(fromReceiptLine line: String) -> [String]? {
        guard let range = line.range(of: "encoders ") else { return nil }
        let tail = line[range.upperBound...].trimmingCharacters(in: .whitespaces)
        guard !tail.isEmpty, tail != "none configured" else { return nil }
        let names = tail.split(separator: "+").map { family(String($0)) }.filter { !$0.isEmpty }
        return names.isEmpty ? nil : names
    }
}

/// The last attribution this process published, for the row that prints it (the encoder row is written before the
/// open, the attribution only exists after it). One writer, any number of readers: same shape as
/// ExportStageCostSnapshot, so the UI never re-derives the open's own reading.
public enum ExportEncoderAttributionLog {
    private static let lock = NSLock()
    private static var latest: ExportEncoderAttribution?

    public static func publish(_ a: ExportEncoderAttribution) {
        lock.lock(); latest = a; lock.unlock()
    }

    public static func last() -> ExportEncoderAttribution? {
        lock.lock(); defer { lock.unlock() }; return latest
    }

    /// A new run starts with no attribution: the previous run's open says nothing about this one.
    public static func reset() {
        lock.lock(); latest = nil; lock.unlock()
    }
}
