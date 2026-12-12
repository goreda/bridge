import Foundation
import GorAVPlaybackCore

var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1; print("FAIL \(name) \(detail())") }
}

func entry(_ id: Int, _ kind: TrackSurfaceKind, albumArt: Bool = false, codec: String = "x") -> TrackListEntry {
    TrackListEntry(id: id, type: kind, codec: codec, language: nil, title: nil, isDefault: false,
                   isSelected: false, mainSelection: nil, isExternal: false, externalFilename: nil,
                   isImage: nil, isAlbumArt: albumArt, containerIndex: id)
}
func snapshot(_ entries: [TrackListEntry]) -> TrackSurfaceSnapshot { TrackSurfaceSnapshot(trackList: entries) }

// S1 audio with no video at all is audio-only, by the no-video rule
let s1 = labMusicPresentation(for: snapshot([entry(0, .audio, codec: "aac")]))
check("S1", s1.engineMode == .audioOnly && s1.reason == .noVideoTrack, "got \(s1.engineMode)/\(s1.reason)")

// S2 audio plus a real video track is video
let s2 = labMusicPresentation(for: snapshot([entry(0, .audio), entry(1, .video, codec: "h264")]))
check("S2", s2.engineMode == .video && s2.reason == .none, "got \(s2.engineMode)/\(s2.reason)")

// S3 audio plus ONLY an attached picture is audio-only: the pinned music-session rule
let s3 = labMusicPresentation(for: snapshot([entry(0, .audio), entry(1, .video, albumArt: true, codec: "mjpeg")]))
check("S3", s3.engineMode == .audioOnly && s3.reason == .noVideoTrack, "got \(s3.engineMode)/\(s3.reason)")

// S4 video with no audio is video: audio must be present for the rule to fire
let s4 = labMusicPresentation(for: snapshot([entry(1, .video, codec: "h264")]))
check("S4", s4.engineMode == .video && s4.reason == .none, "got \(s4.engineMode)/\(s4.reason)")

// S5 album art next to a real video does not make it audio-only
let s5 = labMusicPresentation(for: snapshot([entry(0, .audio), entry(1, .video, albumArt: true), entry(2, .video, codec: "h264")]))
check("S5", s5.engineMode == .video && s5.reason == .none, "got \(s5.engineMode)/\(s5.reason)")

// S6 subtitles count for neither side
let s6 = labMusicPresentation(for: snapshot([entry(0, .audio), entry(1, .sub, codec: "subrip"), entry(2, .sub, codec: "hdmv_pgs_subtitle")]))
check("S6", s6.engineMode == .audioOnly && s6.reason == .noVideoTrack, "got \(s6.engineMode)/\(s6.reason)")

// S7 an empty surface is video: nothing to be audio-only about
let s7 = labMusicPresentation(for: snapshot([]))
check("S7", s7.engineMode == .video && s7.reason == .none, "got \(s7.engineMode)/\(s7.reason)")

// S8 the explicit toggle wins over the inventory rule
var session = LabMusicModeSession()
session.setExplicitAudioOnly(true)
let s8 = labMusicPresentation(for: snapshot([entry(0, .audio), entry(1, .video, codec: "h264")]), session: &session)
check("S8", s8.engineMode == .audioOnly && s8.reason == .explicitToggle, "got \(s8.engineMode)/\(s8.reason)")

// S9 reset keeps the explicit toggle but clears the inventory (the C carrier's rule)
session.reset()
let s9 = labMusicPresentation(for: snapshot([entry(1, .video, codec: "h264")]), session: &session)
check("S9", s9.engineMode == .audioOnly && s9.reason == .explicitToggle, "got \(s9.engineMode)/\(s9.reason)")

// S10 the generation bumps on reset and is visible through the binding
var gen = LabMusicModeSession()
gen.reset()
let s10 = labMusicPresentation(for: snapshot([entry(0, .audio)]), session: &gen)
check("S10", s10.sessionGeneration == 1, "generation=\(s10.sessionGeneration)")

// S11 the background follows the mode: blackNoArt for audio-only, video otherwise
let s11a = labMusicPresentation(for: snapshot([entry(0, .audio)]))
let s11b = labMusicPresentation(for: snapshot([entry(1, .video, codec: "h264")]))
check("S11", s11a.background == .blackNoArt && s11b.background == .video, "a=\(s11a.background) b=\(s11b.background)")

// S12 the binding does not mutate the snapshot it read
let original = snapshot([entry(0, .audio), entry(1, .video, albumArt: true)])
let before = original
_ = labMusicPresentation(for: original)
check("S12", original == before, "snapshot changed")

// S13 the counted inventory is the surface's own counts, exposed for the caller that wants the numbers
let inv = labMusicModeInventory(for: snapshot([entry(0, .audio), entry(1, .audio), entry(2, .video, albumArt: true), entry(3, .video, codec: "h264"), entry(4, .sub)]))
check("S13", inv.audioTracks == 2 && inv.nonAttachedVideoTracks == 1, "inv=\(inv)")

// S14 artwork availability stays false from this seam, as the classifier declares
check("S14", s11a.artworkAvailable == false, "artwork=\(s11a.artworkAvailable)")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
