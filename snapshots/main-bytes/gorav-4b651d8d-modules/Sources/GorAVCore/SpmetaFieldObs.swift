import Foundation

// B4-STEREO-META wire observation (lane: stereo/photon): one field
// observation in one source slot, mirroring spmeta_obs_t. Moved to
// GorAVCore with the stereo cluster (L0); the resolver feed and the
// override records stay in GorAVPlaybackCore.
// Layer: L0

/// One field observation in one source slot, mirroring spmeta_obs_t
/// (ordinals are the C enum values; do not renumber).
public struct SpmetaFieldObs: Equatable, Sendable {
    /// spmeta_value_kind_t: 0 UNSET, 1 KNOWN, 2 UNKNOWN.
    public let kind: Int
    /// Normalized enum value when kind == KNOWN (spmeta_layout_t /
    /// spmeta_eye_order_t / spmeta_projection_t ordinal).
    public let norm: Int
    /// Wire code when kind == UNKNOWN.
    public let raw: UInt32
    /// spmeta_source_t: 1 CONTAINER, 2 TRACK, 3 CODEC, 4 OVERRIDE.
    public let source: Int
    /// spmeta_format_t: 1 MKV, 2 MP4, 3 H264.
    public let format: Int
    public init(kind: Int, norm: Int, raw: UInt32, source: Int, format: Int) {
        self.kind = kind; self.norm = norm; self.raw = raw
        self.source = source; self.format = format
    }
}


