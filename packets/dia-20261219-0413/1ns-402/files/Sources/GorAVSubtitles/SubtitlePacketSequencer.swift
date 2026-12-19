import Foundation

/// Unique cue identity for packet-fed text subtitles (embedded tracks).
///
/// A decoder hands over one cue per packet, and packets carry no cue number,
/// so a wiring that numbers each packet cue 1 gives every cue on the track
/// the same SubtitleController.CueIdentity (trackContentID, cueIndex). That
/// breaks two guarantees built on per-instance cue identity:
/// - SubtitleCueOutput is emit-on-change: a switch between two cues with the
///   same identity emits nothing, so the new cue never reaches the consumer.
/// - SubtitleCueConsumer clears a slot only when a disappeared identity
///   matches the active one, so a late disappeared belonging to an old packet
///   cue clears the current cue when the identities collide.
///
/// The sequencer issues a strictly increasing index per accepted cue, so
/// every packet-fed cue instance is a distinct identity and both guarantees
/// hold. Indexing starts at 1, matching the SRT sequence convention.
///
/// The caller keeps trackContentID stable for the packet stream's lifetime;
/// a replaced source starts a fresh sequencer alongside its fresh track
/// identity. A cue delivered again after a seek is a new instance and takes
/// the next index, so a disappeared belonging to its pre-seek instance can
/// never match it.
public struct SubtitlePacketSequencer: Equatable, Sendable {

    /// Cues issued so far; the next cue takes index issuedCount + 1.
    public private(set) var issuedCount: Int = 0

    public init() {}

    /// Mint the cue for one decoded packet. Times pass through unchanged:
    /// zero-duration or inverted cues hold nothing under the half-open
    /// interval rule, and non-finite times are never active.
    public mutating func accept(startSeconds: Double, endSeconds: Double,
                                lines: [String], styleName: String? = nil) -> SubtitleCue {
        let cue = SubtitleCue(index: issuedCount + 1, startSeconds: startSeconds,
                              endSeconds: endSeconds, lines: lines, styleName: styleName)
        issuedCount += 1
        return cue
    }
}
