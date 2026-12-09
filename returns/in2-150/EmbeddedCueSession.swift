// EmbeddedCueSession.swift (in2-150, new, pure, Foundation only). Session side for embedded
// subtitle packets: owns one EmbeddedCueDecoder (in2-57) per subtitle stream, the stream
// selection and the counters, and turns a packet tapped at the demux drop (in2-144
// subtitlePacketSink) into .appeared events for SubtitleSidecarSession.routeEmbedded.
import Foundation

public final class EmbeddedCueSession {
    public struct Counters: Equatable, Sendable {
        public var registeredStreams = 0
        public var refusedCodec = 0         // registerStream with a codec name we cannot decode
        public var packetsSelected = 0
        public var packetsUnselected = 0    // a registered but not selected stream
        public var packetsUnknownStream = 0
        public var cuesAppeared = 0
        public init() {}
    }
    public private(set) var counters = Counters()
    /// DEFAULT (flagged): the first successfully registered stream is selected. No language or
    /// forced-track metadata reaches this layer.
    public private(set) var selectedStream: Int?
    private var decoders: [Int: EmbeddedCueDecoder] = [:]
    public init() {}

    /// avcodec name -> decoder codec; nil = not decodable here.
    public static func codec(avcodecName: String) -> EmbeddedCueDecoder.Codec? {
        switch avcodecName {
        case "subrip": return .srt
        case "ass", "ssa": return .ass
        case "webvtt": return .webvtt
        default: return nil
        }
    }

    /// Register one subtitle stream of the open container. Cue identity follows the in2-57 README
    /// DEFAULTS (flagged): slot .primary, trackContentID 0, the parser's per-packet cueIndex (1).
    /// Identity across packets is NOT unique; goreda's rule is open.
    @discardableResult
    public func registerStream(index: Int, avcodecName: String, header: Data?) -> Bool {
        guard let codec = Self.codec(avcodecName: avcodecName) else { counters.refusedCodec += 1; return false }
        decoders[index] = EmbeddedCueDecoder(codec: codec, header: header, slot: .primary, trackContentID: 0)
        counters.registeredStreams += 1
        if selectedStream == nil { selectedStream = index }
        return true
    }

    /// One tapped packet -> the events to route ([] when dropped or the decoder refused it).
    public func packet(streamIndex: Int, payload: Data, pts: Double, duration: Double) -> [CueOutputEvent] {
        guard let decoder = decoders[streamIndex] else { counters.packetsUnknownStream += 1; return [] }
        guard streamIndex == selectedStream else { counters.packetsUnselected += 1; return [] }
        counters.packetsSelected += 1
        let events = decoder.cues(payload: payload, pts: pts, duration: duration)
        counters.cuesAppeared += events.count
        return events
    }

    /// Seek reset: counters only. The stream set is a container property, so the decoders and the
    /// selection stay; a new container gets a new EmbeddedCueSession from the open path (flagged).
    public func reset() { counters = Counters() }
}
