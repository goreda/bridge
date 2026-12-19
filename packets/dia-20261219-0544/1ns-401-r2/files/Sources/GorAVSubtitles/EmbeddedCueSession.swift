// EmbeddedCueSession.swift. Session side for embedded
// subtitle packets: owns one EmbeddedCueDecoder per subtitle stream, the stream
// selection and the counters, and turns a packet tapped at the demux drop (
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
        public var cuesRefused = 0          // a selected packet the decoder refused, with the reason in lastRefusal
        public init() {}
    }
    public private(set) var counters = Counters()
    /// Why the last selected packet produced no cue; nil when it produced cues or none was fed.
    public private(set) var lastRefusal: EmbeddedCueDecoder.CueDecodeRefusal?
    /// DEFAULT (flagged): the first successfully registered stream is selected. No language or
    /// forced-track metadata reaches this layer.
    public private(set) var selectedStream: Int?
    /// The slot every packet-fed cue of the selected stream is emitted under.
    public private(set) var selectedSlot: SubtitleController.Slot = .primary
    private var decoders: [Int: EmbeddedCueDecoder] = [:]
    /// One sequencer per stream: the cue index source for that stream's packets.
    private var sequencers: [Int: SubtitlePacketSequencer] = [:]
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

    /// Register one subtitle stream of the open container.
    ///
    /// Cue identity rule: a packet-fed cue instance takes the next index from its
    /// stream's SubtitlePacketSequencer, and the stream's own trackContentID keeps
    /// two streams apart, so one cue instance never shares an identity with another.
    /// The parser's per-packet index is not used as identity: every packet cue
    /// carries index 1, which would collide on the track (see
    /// SubtitlePacketSequencer for the two guarantees that depend on uniqueness).
    @discardableResult
    public func registerStream(index: Int, avcodecName: String, header: Data?) -> Bool {
        guard let codec = Self.codec(avcodecName: avcodecName) else { counters.refusedCodec += 1; return false }
        decoders[index] = EmbeddedCueDecoder(codec: codec, header: header, slot: .primary,
                                             trackContentID: Self.trackContentID(forStream: index))
        counters.registeredStreams += 1
        if selectedStream == nil { selectedStream = index }
        return true
    }

    /// Stable identity for one embedded stream: the stream index offset by one, so
    /// it is never 0 (the flagged sidecar default) and never equal across streams.
    public static func trackContentID(forStream index: Int) -> UInt64 { UInt64(index) + 1 }

    /// Indices of the streams registered on this session, in registration order.
    public var registeredStreamIndices: [Int] { decoders.keys.sorted() }

    /// Select one registered stream for packet routing and set the slot its cues
    /// are emitted under. Returns false when the stream was never registered, so a
    /// caller never reports a selection that did not happen.
    @discardableResult
    public func selectStream(index: Int, slot: SubtitleController.Slot) -> Bool {
        guard decoders[index] != nil else { return false }
        selectedStream = index
        selectedSlot = slot
        return true
    }

    /// One tapped packet -> the events to route ([] when dropped or the decoder refused it).
    public func packet(streamIndex: Int, payload: Data, pts: Double, duration: Double) -> [CueOutputEvent] {
        guard let decoder = decoders[streamIndex] else { counters.packetsUnknownStream += 1; return [] }
        guard streamIndex == selectedStream else { counters.packetsUnselected += 1; return [] }
        counters.packetsSelected += 1
        let decoded: [CueOutputEvent]
        switch decoder.cuesChecked(payload: payload, pts: pts, duration: duration) {
        case .failure(let why):
            counters.cuesRefused += 1
            lastRefusal = why
            return []
        case .success(let events):
            lastRefusal = nil
            decoded = events
        }
        var events: [CueOutputEvent] = []
        events.reserveCapacity(decoded.count)
        for event in decoded {
            switch event {
            case .appeared(_, _, let cue):
                var sequencer = sequencers[streamIndex] ?? SubtitlePacketSequencer()
                let minted = sequencer.accept(startSeconds: cue.startSeconds, endSeconds: cue.endSeconds,
                                              lines: cue.lines, styleName: cue.styleName)
                sequencers[streamIndex] = sequencer
                events.append(.appeared(slot: selectedSlot,
                                        identity: SubtitleController.CueIdentity(
                                            trackContentID: Self.trackContentID(forStream: streamIndex),
                                            cueIndex: minted.index),
                                        cue: minted))
            case .disappeared:
                events.append(event)
            }
        }
        counters.cuesAppeared += events.count
        return events
    }

    /// Seek reset: counters only. The stream set is a container property, so the decoders and the
    /// selection stay; a new container gets a new EmbeddedCueSession from the open path (flagged).
    public func reset() {
        counters = Counters()
        // The sequencers are deliberately NOT reset: a cue delivered again after a
        // seek is a new instance and takes the next index, so a disappeared
        // belonging to its pre-seek instance can never match it.
    }
}

/// Stream pick for a demuxed subtitle stream. nil = not chosen.
/// srt/subrip -> .srt, ass/ssa -> .ass with the extradata as header, webvtt -> .webvtt.
public func embeddedStreamCodec(_ codecID: String, extradata: Data?) -> (EmbeddedCueDecoder.Codec, Data?)? {
    let name = codecID == "srt" ? "subrip" : codecID
    guard let c = EmbeddedCueSession.codec(avcodecName: name) else { return nil }
    return (c, c == .ass ? extradata : nil)
}
