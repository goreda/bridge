// GorAVPlaybackCore/PlaybackStateReading.swift
// One reading of what the session says about itself: hwdec-current and idle-active through
// their typed readers, in one value a caller can print. Pure Foundation, Linux-compiled.
// Engine: gorav

import Foundation

/// The store's answer for the two properties that name the player's decode and idle state.
///
/// Both are published by the session at open (GorAVEmbeddedSession.publishOpenObservations) and,
/// until this type, nothing read them. Each field keeps the reader's own answer: a refusal stays a
/// refusal and is never folded into `.off` or `.loaded`.
public struct PlaybackStateReading: Equatable, Sendable {
    public let idle: Result<IdleState, IdleRefusal>
    public let hardwareDecode: Result<HardwareDecodeState, HardwareDecodeRefusal>

    public init(store: ObservationStore) {
        self.idle = readIdle(from: store, property: .idleActive)
        self.hardwareDecode = readHardwareDecode(from: store, property: .hwdecCurrent)
    }

    /// `off`, the decoder's own name, or the refusal's own case name. Never a decoder named `no`.
    public var hardwareDecodeText: String {
        switch hardwareDecode {
        case .success(.off): return "off"
        case .success(.decoder(let name)): return name
        case .failure(.unavailable): return "unavailable"
        case .failure(.wrongShape): return "wrong-shape"
        case .failure(.emptyName): return "empty-name"
        }
    }

    /// `idle`, `loaded`, or the refusal's own case name.
    public var idleText: String {
        switch idle {
        case .success(.idle): return "idle"
        case .success(.loaded): return "loaded"
        case .failure(.unavailable): return "unavailable"
        case .failure(.wrongShape): return "wrong-shape"
        }
    }

    /// One line for a log or status field: `hwdec-current=off idle-active=loaded`.
    /// The property names are kept so the line greps the way the LEDGER rows do.
    public var statusLine: String {
        "hwdec-current=\(hardwareDecodeText) idle-active=\(idleText)"
    }
}
