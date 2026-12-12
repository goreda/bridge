import Foundation

/// The classifier's inventory, taken from the track surface the shell already publishes.
///
/// The pinned rule is "audio present AND zero NON-attached-picture video tracks". The surface knows both
/// halves: `TrackListEntry.type` says which kind a track is, and `TrackListEntry.isAlbumArt` says whether
/// a video entry is an attached picture. This is that rule in one place, instead of a paragraph in the
/// classifier's header telling callers to derive it themselves.
public struct LabMusicModeInventory: Equatable, Sendable {
    public let audioTracks: Int
    public let nonAttachedVideoTracks: Int

    public init(audioTracks: Int, nonAttachedVideoTracks: Int) {
        self.audioTracks = max(0, audioTracks)
        self.nonAttachedVideoTracks = max(0, nonAttachedVideoTracks)
    }
}

/// Count the two numbers the classifier needs. Subtitle entries count for neither.
public func labMusicModeInventory(for snapshot: TrackSurfaceSnapshot) -> LabMusicModeInventory {
    var audio = 0
    var video = 0
    for entry in snapshot.trackList {
        switch entry.type {
        case .audio:
            audio += 1
        case .video:
            if !entry.isAlbumArt { video += 1 }
        case .sub:
            break
        }
    }
    return LabMusicModeInventory(audioTracks: audio, nonAttachedVideoTracks: video)
}

/// Classify one snapshot with a fresh session: the whole of what a caller holding a surface needs.
public func labMusicPresentation(for snapshot: TrackSurfaceSnapshot) -> LabMusicPresentation {
    var session = LabMusicModeSession()
    return labMusicPresentation(for: snapshot, session: &session)
}

/// Classify into a session the caller keeps, so the explicit toggle and the session generation survive
/// across snapshots exactly as the C carrier keeps them.
public func labMusicPresentation(
    for snapshot: TrackSurfaceSnapshot,
    session: inout LabMusicModeSession
) -> LabMusicPresentation {
    let inventory = labMusicModeInventory(for: snapshot)
    session.setTrackInventory(
        audioTracks: inventory.audioTracks,
        nonAttachedVideoTracks: inventory.nonAttachedVideoTracks
    )
    return session.evaluate()
}
