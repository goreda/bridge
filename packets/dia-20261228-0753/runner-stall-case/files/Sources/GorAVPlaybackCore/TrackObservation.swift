import Foundation
import GorAVStateModels

/// TRACK OBSERVATIONS. mpv answers sid and aid with the container index of the selected stream,
/// or the literal "no" when the track is disabled, and gor's scripts observe those names
/// directly. The session already publishes sid when a subtitle is selected; aid had no publisher
/// at all, so a host could ask the session for the audio track but could not observe it.
public enum TrackKind: String, Equatable, Sendable {
    case audio
    case subtitle

    public var property: ObservationProperty {
        switch self {
        case .audio: return .aid
        case .subtitle: return .sid
        }
    }
}

/// The observation a bound stream index produces, in mpv's own shape: the decimal container
/// index, or "no" when there is no selection. Never an empty string, and never a fabricated
/// absence: a stream at index 0 is a real stream and reads as "0".
public func trackObservation(_ kind: TrackKind,
                             index: Int32?) -> (property: ObservationProperty, value: ObservationValue) {
    (kind.property, .string(index.map { String($0) } ?? "no"))
}

/// Publishes a track observation and answers whether the store changed. One call site per kind,
/// so the session cannot publish a track it did not bind.
@discardableResult
public func publishTrackObservation(_ kind: TrackKind, index: Int32?,
                                    to store: ObservationStore) -> Bool {
    let observed = trackObservation(kind, index: index)
    return store.publish(observed.property, observed.value)
}
