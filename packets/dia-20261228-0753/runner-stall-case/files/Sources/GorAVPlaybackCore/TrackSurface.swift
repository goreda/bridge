import GorAVStateModels
// GorAVPlaybackCore/TrackSurface.swift
// Pure value types for one track-list and current-tracks view computed from container inventory, bound stream indices and the committed sidecar selection.
// Uses: none
// Engine: gorav

/// Track kind as mpv reports it (stream_type_name).
public enum TrackSurfaceKind: String, Equatable, Sendable, CaseIterable {
    case video
    case audio
    case sub
}

/// One container track as the surface needs it (mirrors
/// MediaInventory.Track without importing the FFmpeg adapter - same
/// decoupling pattern as AudioTrackInfo over the audio rows).
public struct TrackSurfaceContainerTrack: Equatable, Sendable {
    /// Container stream index (avformat stream index, not an ordinal).
    public let index: Int
    public let kind: TrackSurfaceKind
    /// avcodec name (e.g. "h264", "aac", "subrip", "hdmv_pgs_subtitle").
    public let codec: String
    public let language: String?
    public let title: String?
    public let isDefault: Bool
    public let isAttachedPicture: Bool
    public init?(index: Int, kind: TrackSurfaceKind, codec: String, language: String?,
                 title: String?, isDefault: Bool, isAttachedPicture: Bool) {
        guard index >= 0, !codec.isEmpty else { return nil }
        self.index = index; self.kind = kind; self.codec = codec
        self.language = language; self.title = title
        self.isDefault = isDefault; self.isAttachedPicture = isAttachedPicture
    }
}

/// One discovered subtitle sidecar (mirrors SubtitleAutoLoad.Candidate
/// without importing GorAVSubtitles). The path is the identity: discovery
/// canonicalizes, so equal paths ARE the same file.
public struct TrackSurfaceSidecar: Equatable, Sendable {
    /// Canonical local path of the sidecar file.
    public let path: String
    /// nil for an exact-basename match; otherwise the tag between the video
    /// basename and the extension (usually a language code).
    public let tag: String?
    /// "srt" or "ass" ("ssa" is normalized to "ass" by discovery).
    public let format: String
    public init?(path: String, tag: String?, format: String) {
        guard !path.isEmpty, !format.isEmpty else { return nil }
        self.path = path; self.tag = tag; self.format = format
    }
}

/// Actual selection state, fed by the session/decoder facts. nil means
/// nothing of that kind is bound/selected right now.
public struct TrackSurfaceSelection: Equatable, Sendable {
    /// Bound video container stream index (decoder's actual pick).
    public var videoStreamIndex: Int?
    /// Bound audio container stream index (decoder's actual pick, after
    /// any setAudioTrack re-bind).
    public var audioStreamIndex: Int?
    /// Committed subtitle sidecar path (SubtitleSidecarSession's actual
    /// accepted primary selection); nil when no subtitle is selected.
    public var subtitleSidecarPath: String?
    public init(videoStreamIndex: Int? = nil, audioStreamIndex: Int? = nil,
                subtitleSidecarPath: String? = nil) {
        self.videoStreamIndex = videoStreamIndex
        self.audioStreamIndex = audioStreamIndex
        self.subtitleSidecarPath = subtitleSidecarPath
    }
}

/// Per-session stable id assignment (mpv find_new_tid shape, gorav
/// stability rule: see header). Value type: the wiring layer owns one
/// instance per session and passes it inout to every build; a session
/// reset starts a fresh map (new file, new ids - same as mpv).
public struct TrackSurfaceIDs: Equatable, Sendable {
    /// Identity key -> id. Container: "c/<kind>/<index>". External:
    /// "x/<path>". Keys are derived, never untrusted text passthrough.
    public private(set) var assigned: [String: Int] = [:]
    /// Next free id per kind. Monotonic within the map: never reuses.
    public private(set) var next: [TrackSurfaceKind: Int] = [.video: 1, .audio: 1, .sub: 1]
    public init() {}
    /// The stable id for one identity: the known id when seen before,
    /// else the next free id for the kind (max-assigned + 1 by
    /// construction order, mpv-compatible for a fresh map).
    public mutating func id(kind: TrackSurfaceKind, containerIndex: Int?, sidecarPath: String?) -> Int {
        let key: String
        if let index = containerIndex { key = "c/\(kind.rawValue)/\(index)" }
        else if let path = sidecarPath { key = "x/\(path)" }
        else { key = "c/\(kind.rawValue)/unknown" }
        if let existing = assigned[key] { return existing }
        let fresh = next[kind]!
        assigned[key] = fresh
        next[kind] = fresh + 1
        return fresh
    }
}

/// The gorav-honest subset of an mpv track-list entry. Every field is
/// sourced from the container inventory, discovery, the selection facts,
/// or an explicit caller-fed still-image fact - no fabricated values.
public struct TrackListEntry: Equatable, Sendable {
    /// mpv user_tid shape: per-type, 1-based; session-stable through
    /// TrackSurfaceIDs (see header).
    public let id: Int
    public let type: TrackSurfaceKind
    public let codec: String
    public let language: String?
    public let title: String?
    public let isDefault: Bool
    public let isSelected: Bool
    /// mpv main-selection: the selection order (0 = the single/primary
    /// selection), nil when not selected.
    public let mainSelection: Int?
    public let isExternal: Bool
    /// Sidecar path for external subtitle tracks; nil otherwise.
    public let externalFilename: String?
    /// Video only: still-image fact. nil = UNKNOWN (MediaInventory cannot
    /// distinguish a non-attached still; see header) - readers must surface
    /// typed unavailable, never false. Always nil on non-video entries.
    public let isImage: Bool?
    /// Video only: attached-picture disposition, a known container fact.
    /// Always false on non-video entries.
    public let isAlbumArt: Bool
    /// gorav source identity: the container stream index, nil for external
    /// tracks. (mpv src-id/ff-index analogue; kept off the mpv field set
    /// so the mpv-shaped fields stay exactly mpv-shaped.)
    public let containerIndex: Int?

    public init(id: Int, type: TrackSurfaceKind, codec: String, language: String?,
                title: String?, isDefault: Bool, isSelected: Bool, mainSelection: Int?,
                isExternal: Bool, externalFilename: String?, isImage: Bool?,
                isAlbumArt: Bool, containerIndex: Int?) {
        self.id = id; self.type = type; self.codec = codec
        self.language = language; self.title = title
        self.isDefault = isDefault; self.isSelected = isSelected
        self.mainSelection = mainSelection; self.isExternal = isExternal
        self.externalFilename = externalFilename; self.isImage = isImage
        self.isAlbumArt = isAlbumArt; self.containerIndex = containerIndex
    }
}

public enum TrackSurfaceRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// Two container tracks carry the same stream index: any pick among
    /// them would be arbitrary (same contract as
    /// AudioTrackRefusal.duplicateIndex).
    case duplicateContainerIndex(Int)
    /// Two discovered sidecars carry the same canonical path: one file
    /// would produce two entries and any selected-mark among them would
    /// be arbitrary (architect ruling Nov24). Typed refusal at build.
    case duplicateSidecarPath(String)
    /// More than one entry of a kind marked selected: current-tracks
    /// cannot pick one arbitrarily.
    case ambiguousSelection(TrackSurfaceKind)
    /// A sub selection request carrying BOTH a container index and a
    /// sidecar path: ambiguous target, typed refusal.
    case ambiguousSubSelectionRequest
    /// current-tracks/<kind> with nothing selected: mpv M_PROPERTY_UNAVAILABLE.
    case noSelection(TrackSurfaceKind)
    /// A known property whose value is not knowable from the admitted
    /// facts (e.g. current-tracks/video/image without a still-image fact):
    /// mpv M_PROPERTY_UNAVAILABLE at field level. Never a guessed value.
    case fieldUnavailable(String)
    /// A property accessor this surface does not carry.
    case unknownProperty(String)
    /// Selection request naming a container index the inventory does not
    /// have (or not of the requested kind).
    case trackAbsent(TrackSurfaceKind, Int)
    /// Bitmap subtitle codecs (hdmv_pgs_subtitle, dvd_subtitle, ...) stay
    /// on their own decode path; the text-selection seam refuses them
    /// typed rather than pretending a text track was selected.
    case bitmapSubtitleNotTextSelectable(Int)
    /// Sidecar selection request for a path discovery never produced
    /// (mirrors SubtitleSidecarPlanRefusal.notDiscovered).
    case sidecarNotDiscovered(String)
    /// Sidecar selection resolving to a non-SRT file (mirrors
    /// SubtitleSidecarPlanRefusal.unsupportedASS).
    case unsupportedSidecarFormat(String)
    public var description: String {
        switch self {
        case .duplicateContainerIndex(let i): return "duplicateContainerIndex(\(i))"
        case .duplicateSidecarPath(let p): return "duplicateSidecarPath(\(p))"
        case .ambiguousSelection(let k): return "ambiguousSelection(\(k.rawValue))"
        case .ambiguousSubSelectionRequest: return "ambiguousSubSelectionRequest"
        case .noSelection(let k): return "noSelection(\(k.rawValue))"
        case .fieldUnavailable(let f): return "fieldUnavailable(\(f))"
        case .unknownProperty(let p): return "unknownProperty(\(p))"
        case .trackAbsent(let k, let i): return "trackAbsent(\(k.rawValue),\(i))"
        case .bitmapSubtitleNotTextSelectable(let i): return "bitmapSubtitleNotTextSelectable(\(i))"
        case .sidecarNotDiscovered(let p): return "sidecarNotDiscovered(\(p))"
        case .unsupportedSidecarFormat(let f): return "unsupportedSidecarFormat(\(f))"
        }
    }
}

/// Bitmap subtitle codecs kept off the text-selection path. Matching is
/// explicit, never a substring guess on untrusted container text.
public let trackSurfaceBitmapSubtitleCodecs: Set<String> = [
    "hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle", "xsub",
]

/// mpv codec name for an external subtitle file format (see header).
public func trackSurfaceSidecarCodec(format: String) -> String {
    format == "srt" ? "subrip" : format
}

/// Immutable inventory/selection view. Equatable so the publishing layer
/// can dedup exactly like ObservationStore does: publish when the snapshot
/// changes, notify nobody when it does not. No new protocol.
public struct TrackSurfaceSnapshot: Equatable, Sendable {
    /// mpv track-list: every entry, container tracks in container order
    /// then external subtitle tracks in discovery order.
    public let trackList: [TrackListEntry]

    /// Direct construction for hosts that already hold entries (the
    /// session's own stored snapshot). Builds through TrackSurface.build
    /// get duplicate-identity rejection and stable ids; a hand-built list
    /// is the caller's own responsibility.
    public init(trackList: [TrackListEntry]) {
        self.trackList = trackList
    }

    /// current-tracks/<kind>: the selected entry, or a typed refusal.
    /// Exactly one selected entry per kind is required: zero is mpv
    /// UNAVAILABLE (.noSelection), more than one is .ambiguousSelection -
    /// never a first-match arbitrary pick.
    public func currentTrack(_ kind: TrackSurfaceKind) -> Result<TrackListEntry, TrackSurfaceRefusal> {
        let selected = trackList.filter { $0.type == kind && $0.isSelected }
        guard let e = selected.first else { return .failure(.noSelection(kind)) }
        guard selected.count == 1 else { return .failure(.ambiguousSelection(kind)) }
        return .success(e)
    }

    /// Menu rows for one kind: (id, title) in track-list order. Title falls
    /// back to the language, then "Track <id>", the same order the mpv
    /// track-list reader uses. Embedded subtitle entries are never selectable
    /// here; this only lists them.
    public func menuRows(_ kind: TrackSurfaceKind) -> [(id: Int, title: String)] {
        trackList.filter { $0.type == kind }.map {
            (id: $0.id, title: $0.title ?? $0.language ?? "Track \($0.id)")
        }
    }

    /// current-tracks/<kind>/id.
    public func currentTrackID(_ kind: TrackSurfaceKind) -> Result<Int, TrackSurfaceRefusal> {
        currentTrack(kind).map { $0.id }
    }

    /// current-tracks/<kind>/codec.
    public func currentTrackCodec(_ kind: TrackSurfaceKind) -> Result<String, TrackSurfaceRefusal> {
        currentTrack(kind).map { $0.codec }
    }

    /// current-tracks/video/image: the still-image FACT or typed
    /// .fieldUnavailable - never a guessed false (see header).
    public func videoImage() -> Result<Bool, TrackSurfaceRefusal> {
        currentTrack(.video).flatMap { e in
            guard let known = e.isImage else { return .failure(.fieldUnavailable("image")) }
            return .success(known)
        }
    }

    /// current-tracks/video/albumart: the attached-picture disposition is
    /// a known container fact, a plain Bool.
    public func videoAlbumArt() -> Result<Bool, TrackSurfaceRefusal> {
        currentTrack(.video).map { $0.isAlbumArt }
    }

    /// Field access by mpv property suffix ("id", "codec", "image",
    /// "albumart", "type", "lang", "title"): the typed refusal for
    /// anything outside the carried set or not knowable.
    public func currentTrackField(_ kind: TrackSurfaceKind, _ field: String)
        -> Result<String, TrackSurfaceRefusal> {
        currentTrack(kind).flatMap { e in
            switch field {
            case "id": return .success(String(e.id))
            case "type": return .success(e.type.rawValue)
            case "codec": return .success(e.codec)
            case "lang":
                guard let v = e.language else { return .failure(.fieldUnavailable("lang")) }
                return .success(v)
            case "title":
                guard let v = e.title else { return .failure(.fieldUnavailable("title")) }
                return .success(v)
            case "image":
                guard kind == .video else { return .failure(.unknownProperty("image on \(kind.rawValue)")) }
                guard let known = e.isImage else { return .failure(.fieldUnavailable("image")) }
                return .success(known ? "yes" : "no")
            case "albumart":
                guard kind == .video else { return .failure(.unknownProperty("albumart on \(kind.rawValue)")) }
                return .success(e.isAlbumArt ? "yes" : "no")
            default:
                return .failure(.unknownProperty(field))
            }
        }
    }
}

// M1/M2 track surface (architect dispatch Nov24, items 3+4): ONE
// inventory/selection view seam for mpv track-list and
// current-tracks/{video,audio,sub}, computed from facts the product already
// owns - the opened container's MediaInventory, the actual bound stream
// indices, and the committed sidecar subtitle selection. Pure Swift value
// types, Linux-verifiable; the Darwin session publish wiring is a separate
// claim on the P30-owned session file, exactly like AudioTrackPlan
// (199r-01) and SubtitleSidecarPlan (199r-03) before it. Until that
// adoption this file changes no runtime behavior.
//
// Reference semantics (mpv v0.41.0, exact tagged source):
// - track-list entry fields: player/command.c get_track_entry 2006-2110
//   (id=track->user_tid, type, codec, lang, title, default, selected,
//   main-selection, external, external-filename, image, albumart).
// - current-tracks/<kind>: player/command.c mp_property_current_tracks
//   2244-2298: the selected track's entry, UNAVAILABLE when nothing of
//   that kind is selected. gorav: typed .noSelection refusal, never a
//   fabricated empty entry.
// - ids: player/loadfile.c find_new_tid 385-396: per-type, 1-based,
//   assigned in track-add order. gorav STABILITY rule (architect ruling
//   Nov24): ids come from TrackSurfaceIDs, which keeps the id of every
//   identity it has seen within the session and never renumbers on
//   refresh; a re-appearing identity keeps its ORIGINAL id (mpv reuses
//   freed ids after removal - gorav deliberately never reuses, so a stale
//   observer can never bind a different track through a recycled id).
// - image/albumart: demux/demux_lavf.c 668-679 (is_image) + 723-752:
//   albumart is the attached-picture disposition - a KNOWN container
//   fact, carried as Bool. image is a still-stream fact mpv derives from
//   nb_frames and the demuxer identity, which MediaInventory does NOT
//   carry; answering "false" there would be a guessed property value
//   (architect ruling Nov24). So `image` is tri-state: a known fact fed
//   by the caller (selectedVideoIsStillImage - e.g. the image-duration
//   rule actually firing for this source) or typed .fieldUnavailable.
//   Never a guessed false.
// - sidecar codec names: an external .srt opened through lavf reports
//   AV_CODEC_ID_SUBRIP ("subrip"); .ass reports "ass".
//
// Selection facts are INPUTS, not re-derived policy: the video decoder
// binds the FIRST video stream in container order at open
// (FFmpegSoftwareDecoder.swift open, "if videoIndex < 0"), the audio
// decoder binds the first audio stream or the validated preferred index
// (FFmpegSoftwareAudioDecoder.swift 388-407), and setAudioTrack re-binds
// through AudioTrackPlan. This seam never invents its own pick.
//
// Bitmap path preserved: PGS/VobSub (and any non-text) embedded subtitle
// tracks are inventory-visible with their real codec, but selection is a
// typed refusal here - routing embedded subtitles (text or bitmap) to a
// playback path is explicitly not established
// (FFmpegSoftwareAudioDecoder.swift 424-426) and this seam changes nothing
// about the Lab PGS/VobSub bitmap decoders.
//
// Wiring contract for the sole writer (architect ruling Nov24), recorded
// here so adoption cannot drift: feed only actually bound decoder indices
// and the COMMITTED sidecar selection; update on open/adopt/switch/close;
// clear the old generation before publishing; never publish a validated
// selection before the selection was accepted; publish through the
// existing ObservationStore/EmbeddedEvent channels (no parallel
// protocol); ObservationProperty's 17-case contract stays intact until
// intentionally updated with all consumers and tests.

public enum TrackSurface {
    /// Build the snapshot from actual facts. Refuses typed on an ambiguous
    /// inventory BEFORE any id assignment or selection mark, same ordering
    /// as AudioTrackPlan/SubtitleSidecarPlan. Duplicate canonical sidecar
    /// paths refuse the build (one file, one entry).
    ///
    /// `ids` is the session's stable map: pass the same instance on every
    /// refresh so unchanged identities keep their ids (see header).
    ///
    /// `selectedVideoIsStillImage` is the caller-fed image fact (see
    /// header): true/false when the source's still nature is actually
    /// known (e.g. the image-duration rule fired, or the decoder/input
    /// layer reports a still), nil when it is not - the entry then reads
    /// as typed unavailable, never a guessed false.
    public static func build(tracks: [TrackSurfaceContainerTrack],
                             sidecars: [TrackSurfaceSidecar],
                             selection: TrackSurfaceSelection,
                             ids: inout TrackSurfaceIDs,
                             selectedVideoIsStillImage: Bool? = nil)
        -> Result<TrackSurfaceSnapshot, TrackSurfaceRefusal> {
        var seen = Set<Int>()
        for t in tracks where !seen.insert(t.index).inserted {
            return .failure(.duplicateContainerIndex(t.index))
        }
        var seenPaths = Set<String>()
        for s in sidecars where !seenPaths.insert(s.path).inserted {
            return .failure(.duplicateSidecarPath(s.path))
        }
        var entries: [TrackListEntry] = []
        entries.reserveCapacity(tracks.count + sidecars.count)
        for t in tracks {
            let selected: Bool
            switch t.kind {
            case .video: selected = t.index == selection.videoStreamIndex
            case .audio: selected = t.index == selection.audioStreamIndex
            case .sub: selected = false // embedded subs are never the selection today
            }
            let image: Bool? = (t.kind == .video && selected) ? selectedVideoIsStillImage : nil
            entries.append(TrackListEntry(
                id: ids.id(kind: t.kind, containerIndex: t.index, sidecarPath: nil),
                type: t.kind, codec: t.codec,
                language: t.language, title: t.title, isDefault: t.isDefault,
                isSelected: selected, mainSelection: selected ? 0 : nil,
                isExternal: false, externalFilename: nil,
                isImage: image, isAlbumArt: t.kind == .video && t.isAttachedPicture,
                containerIndex: t.index))
        }
        for s in sidecars {
            let selected = s.path == selection.subtitleSidecarPath
            entries.append(TrackListEntry(
                id: ids.id(kind: .sub, containerIndex: nil, sidecarPath: s.path),
                type: .sub, codec: trackSurfaceSidecarCodec(format: s.format),
                language: s.tag, title: nil, isDefault: false,
                isSelected: selected, mainSelection: selected ? 0 : nil,
                isExternal: true, externalFilename: s.path,
                isImage: nil, isAlbumArt: false, containerIndex: nil))
        }
        return .success(TrackSurfaceSnapshot(trackList: entries))
    }

    /// Validate a subtitle selection request against this inventory.
    /// A request carrying BOTH a container index and a sidecar path is
    /// ambiguous and refused before anything else. Embedded subtitle
    /// tracks (text AND bitmap) are inventory-visible but not routed
    /// today: typed refusals, bitmap kept distinct so the caller can
    /// never mistake a PGS track for a selectable text track. Sidecar
    /// requests mirror SubtitleSidecarPlan's refusal contract. A returned
    /// entry carries the id the selection WILL have, so the caller can
    /// publish current-tracks/sub/* after acceptance from facts, not hope.
    public static func validateSubSelection(containerIndex: Int?, sidecarPath: String?,
                                            in snapshot: TrackSurfaceSnapshot)
        -> Result<TrackListEntry, TrackSurfaceRefusal> {
        if containerIndex != nil && sidecarPath != nil {
            return .failure(.ambiguousSubSelectionRequest)
        }
        if let index = containerIndex {
            guard let e = snapshot.trackList.first(where: { $0.containerIndex == index && $0.type == .sub }) else {
                return .failure(.trackAbsent(.sub, index))
            }
            if trackSurfaceBitmapSubtitleCodecs.contains(e.codec) {
                return .failure(.bitmapSubtitleNotTextSelectable(index))
            }
            return .success(e)
        }
        if let path = sidecarPath {
            guard let e = snapshot.trackList.first(where: { $0.isExternal && $0.externalFilename == path }) else {
                return .failure(.sidecarNotDiscovered(path))
            }
            guard e.codec == "subrip" else { return .failure(.unsupportedSidecarFormat(e.codec)) }
            return .success(e)
        }
        return .failure(.unknownProperty("sub selection needs a target"))
    }
}

// MARK: - Async publish controls (wiring ruling Nov24, items 3+4)

/// Generation fence for async track-surface publishes. The session
/// captures this BEFORE an await (audio descriptor read, sidecar select,
/// sidecar auto-load) and rebuilds it AFTER; a mismatch means the legs,
/// source or sidecar namespace moved under the suspended call, so the
/// indices read before the await are stale and nothing may publish.
/// `sidecarSourcePath` is part of the identity because a SAME-OBJECT
/// sidecar session can replaceSource: owner identity alone is not a
/// generation fence. Path identity is not generation EITHER (ABA:
/// replaceSource A->B->A under one await returns the same path), so the
/// caller's MONOTONIC `sidecarSourceRevision` - bumped at every
/// replaceSource and new-source commit, never at seek - carries the
/// generation. A seek moves NO field (sourcePath survives seekBegan),
/// so a seek under the await does not suppress the publish.
public struct TrackSurfaceFence: Equatable, Sendable {
    public var sourceEpoch: UInt64
    public var decoderOwner: ObjectIdentifier?
    public var audioOwner: ObjectIdentifier?
    public var sidecarOwner: ObjectIdentifier?
    public var sidecarSourcePath: String?
    public var sidecarSourceRevision: UInt64
    public init(sourceEpoch: UInt64,
                decoderOwner: ObjectIdentifier? = nil,
                audioOwner: ObjectIdentifier? = nil,
                sidecarOwner: ObjectIdentifier? = nil,
                sidecarSourcePath: String? = nil,
                sidecarSourceRevision: UInt64 = 0) {
        self.sourceEpoch = sourceEpoch
        self.decoderOwner = decoderOwner
        self.audioOwner = audioOwner
        self.sidecarOwner = sidecarOwner
        self.sidecarSourcePath = sidecarSourcePath
        self.sidecarSourceRevision = sidecarSourceRevision
    }
    /// Live only when a current capture exists and every field still
    /// holds exactly. A nil current (no session) is stale.
    public func isCurrent(_ now: TrackSurfaceFence?) -> Bool {
        guard let now else { return false }
        return self == now
    }
    /// Source/sidecar ACCEPTANCE fence: epoch, sidecar owner, sidecar
    /// source path and source revision only. Decoder/audio leg owners are
    /// deliberately excluded: an accepted sidecar selection is a fact of the
    /// sidecar owner and must not be discarded because an unrelated leg
    /// (e.g. an audio-track swap) changed under the await. The leg-read
    /// publish is fenced separately (isCurrent) when indices are re-read.
    public func isSourceCurrent(_ now: TrackSurfaceFence?) -> Bool {
        guard let now else { return false }
        return sourceEpoch == now.sourceEpoch
            && sidecarOwner == now.sidecarOwner
            && sidecarSourcePath == now.sidecarSourcePath
            && sidecarSourceRevision == now.sidecarSourceRevision
    }
}

/// What a menu click on a track-list id resolves to.
public enum TrackSurfaceSelectionTarget: Equatable, Sendable {
    case audio(containerIndex: Int)
    /// An embedded text subtitle stream, selected through the session's
    /// selectSubtitle(trackIndex:slot:).
    case embeddedSubtitle(containerIndex: Int)
    case sidecar(path: String)
}

/// Typed reasons a click on a track-list id is not applied.
public enum TrackSurfaceSelectionRefusal: Error, Equatable, Sendable {
    case noSurface              // the current session has no published surface
    case noOffer                // no list was offered to the user in this session
    case stale(id: Int)         // the entry the user saw is not the entry the id names now
    case unknownID(Int)
    case missingContainerIndex
}

extension TrackSurfaceSnapshot {
    /// Click-time resolution. `offered` is the snapshot the menu was built from;
    /// the entry it showed under `id` must still be the same entry (kind, id,
    /// container index, sidecar path) in THIS snapshot, so a popup built in an
    /// earlier session or before a namespace change never commits to a different
    /// track that happens to reuse the id.
    public func resolveSelection(kind: TrackSurfaceKind, id: Int, offered: TrackSurfaceSnapshot?)
        -> Result<TrackSurfaceSelectionTarget, TrackSurfaceSelectionRefusal> {
        guard kind == .audio || kind == .sub else { return .failure(.unknownID(id)) }
        guard let offered else { return .failure(.noOffer) }
        guard let seen = offered.trackList.first(where: { $0.type == kind && $0.id == id }) else {
            return .failure(.unknownID(id))
        }
        guard let now = trackList.first(where: { $0.type == kind && $0.id == id }),
              now.containerIndex == seen.containerIndex, now.externalFilename == seen.externalFilename,
              now.isExternal == seen.isExternal else { return .failure(.stale(id: id)) }
        switch kind {
        case .audio:
            guard let index = now.containerIndex else { return .failure(.missingContainerIndex) }
            return .success(.audio(containerIndex: index))
        default:
            if now.isExternal, let path = now.externalFilename {
                return .success(.sidecar(path: path))
            }
            guard let index = now.containerIndex else { return .failure(.missingContainerIndex) }
            return .success(.embeddedSubtitle(containerIndex: index))
        }
    }
}

/// Commit decision for an ACCEPTED sidecar selection. The caller passes the
/// owner's outcome unpacked (selected path and its slot, both nil for a
/// refusal) and the slot it requires explicitly; nothing is committed unless
/// the outcome selected that exact slot, the session is neither torn down nor
/// fenced, and the source fence captured before the await still holds.
/// Returns the path to commit, or nil.
public enum TrackSurfaceCommit {
    public static func path<Slot: Equatable>(selectedPath: String?, slot: Slot?, requiredSlot: Slot,
                                             captured: TrackSurfaceFence?, now: TrackSurfaceFence?,
                                             tornDown: Bool, fenced: Bool) -> String? {
        guard let selectedPath, let slot, slot == requiredSlot else { return nil }
        guard !tornDown, !fenced else { return nil }
        guard let captured, captured.isSourceCurrent(now) else { return nil }
        return selectedPath
    }
}

/// Change-only emission gate: emit only when the surface actually moved,
/// including to or from unavailable; an equal value never re-emits.
public enum TrackSurfaceEmission {
    public static func shouldEmit(previous: TrackSurfaceSnapshot?, next: TrackSurfaceSnapshot?) -> Bool {
        previous != next
    }
}
