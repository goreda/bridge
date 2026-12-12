// track-surface-tests/main.swift
// Witness for the track surface: pure-value legs plus a mirror of a real opened container through MediaInventory.
// Uses: Foundation, GorAVCore, GorAVFFmpegAdapter, GorAVPlaybackCore
// Engine: gorav
import Foundation
import GorAVCore
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// M1/M2 track surface witness (architect dispatch Nov24, items 3+4;
// architect ruling Nov24 folded in: duplicate sidecar identity rejected,
// ambiguous sub requests rejected, no arbitrary first-selected pick,
// image is a fact-or-unavailable tri-state, ids session-stable).
// Pure-value section (S/T/V/D/X-series) needs no container; the F-series
// proves the mirror from a REAL opened container through MediaInventory,
// same admitted path as media-inventory-tests.

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (ok || info.isEmpty ? "" : " \(info)"))
    if !ok { failures += 1 }
}

func t(_ index: Int, _ kind: TrackSurfaceKind, _ codec: String,
       lang: String? = nil, title: String? = nil, def: Bool = false, pic: Bool = false) -> TrackSurfaceContainerTrack {
    TrackSurfaceContainerTrack(index: index, kind: kind, codec: codec, language: lang,
                               title: title, isDefault: def, isAttachedPicture: pic)!
}
func s(_ path: String, _ tag: String?, _ format: String) -> TrackSurfaceSidecar {
    TrackSurfaceSidecar(path: path, tag: tag, format: format)!
}

// Container: vid0 h264 (default), aid1 aac eng, aid2 aac tur, sid3 subrip,
// sid4 hdmv_pgs_subtitle; sidecars movie.srt (exact) + movie.tr.srt.
let tracks = [t(0, .video, "h264", def: true),
              t(1, .audio, "aac", lang: "eng"),
              t(2, .audio, "aac", lang: "tur", def: true),
              t(3, .sub, "subrip", lang: "eng"),
              t(4, .sub, "hdmv_pgs_subtitle")]
let sidecars = [s("/m/movie.srt", nil, "srt"), s("/m/movie.tr.srt", "tr", "srt")]

// S-series: id assignment + session-stable mapping (mpv find_new_tid
// shape; gorav never renumbers on refresh, never reuses).
var ids = TrackSurfaceIDs()
let sel0 = TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: 1,
                                 subtitleSidecarPath: "/m/movie.srt")
guard case .success(let snap) = TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                                   selection: sel0, ids: &ids) else {
    check("S0 build succeeds", false); exit(1)
}
check("S1 track-list has all container tracks + sidecars", snap.trackList.count == 7, "\(snap.trackList.count)")
// Swift 6.0.3: arrays of tuples are NOT Equatable; compare mapped strings.
let s2IDs = snap.trackList.map { "\($0.type.rawValue):\($0.id)" }
check("S2 ids per-type 1-based in add order",
      s2IDs == ["video:1", "audio:1", "audio:2", "sub:1", "sub:2", "sub:3", "sub:4"],
      "\(s2IDs)")
check("S3 sidecar ids continue after embedded subs",
      snap.trackList[5].id == 3 && snap.trackList[6].id == 4 && snap.trackList[5].type == .sub)
check("S4 sidecar entries external with filename and subrip codec",
      snap.trackList[5].isExternal && snap.trackList[5].externalFilename == "/m/movie.srt"
        && snap.trackList[5].codec == "subrip")
check("S5 container entries not external, keep container index",
      snap.trackList[0].isExternal == false && snap.trackList[0].containerIndex == 0)
check("S6 bitmap sub inventory-visible with real codec, never selected",
      snap.trackList.contains { $0.type == .sub && $0.codec == "hdmv_pgs_subtitle" && $0.isSelected == false })
// Refresh with the SAME id map and a changed selection: identical ids.
guard case .success(let snapRefresh) = TrackSurface.build(
        tracks: tracks, sidecars: sidecars,
        selection: TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: 2,
                                         subtitleSidecarPath: "/m/movie.tr.srt"),
        ids: &ids) else { check("S7 refresh build succeeds", false); exit(1) }
check("S7 refresh keeps every id stable",
      snapRefresh.trackList.map { $0.id } == snap.trackList.map { $0.id },
      "\(snapRefresh.trackList.map { $0.id })")
check("S8 refresh moves only selection marks",
      snapRefresh.trackList[2].isSelected && !snapRefresh.trackList[1].isSelected
        && snapRefresh.trackList[6].isSelected && !snapRefresh.trackList[5].isSelected)
// A sidecar added later gets the next free sub id; existing ids unchanged.
guard case .success(let snapAdded) = TrackSurface.build(
        tracks: tracks, sidecars: sidecars + [s("/m/movie.de.srt", "de", "srt")],
        selection: sel0, ids: &ids) else { check("S9 added-sidecar build succeeds", false); exit(1) }
check("S9 late sidecar takes next id, earlier entries unchanged",
      snapAdded.trackList[7].id == 5
        && snapAdded.trackList.prefix(7).map { $0.id } == snap.trackList.map { $0.id },
      "\(snapAdded.trackList.map { $0.id })")
// A fresh map (new source/session) renumbers from 1 - same as mpv on a
// new file.
var freshIDs = TrackSurfaceIDs()
let snapFresh = try! TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                        selection: sel0, ids: &freshIDs).get()
check("S10 fresh map renumbers from 1", snapFresh.trackList[6].id == 4)

// T-series: current-tracks views from actual selection facts.
check("T1 current-tracks/video is the bound stream entry",
      (try? snap.currentTrack(.video).get())?.containerIndex == 0)
check("T2 current-tracks/video/id", (try? snap.currentTrackID(.video).get()) == 1)
check("T3 video/albumart false on real video (known disposition)",
      (try? snap.videoAlbumArt().get()) == false)
check("T4 current-tracks/audio is the bound audio entry",
      (try? snap.currentTrack(.audio).get())?.language == "eng")
check("T5 current-tracks/sub/id is the selected sidecar id",
      (try? snap.currentTrackID(.sub).get()) == 3)
check("T6 current-tracks/sub/codec is subrip for the srt sidecar",
      (try? snap.currentTrackCodec(.sub).get()) == "subrip")
check("T7 selected marks main-selection 0, others nil",
      snap.trackList[0].mainSelection == 0 && snap.trackList[1].mainSelection == 0
        && snap.trackList[5].mainSelection == 0 && snap.trackList[2].mainSelection == nil)
let selNoSub = TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: 1)
var idsT8 = TrackSurfaceIDs()
let snapNoSub = try! TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                        selection: selNoSub, ids: &idsT8).get()
check("T8 sub/id with no selection is typed noSelection",
      snapNoSub.currentTrackID(.sub) == .failure(.noSelection(.sub)))
check("T9 sub/codec with no selection is typed noSelection",
      snapNoSub.currentTrackCodec(.sub) == .failure(.noSelection(.sub)))
// Stale fact: a bound index the inventory lacks is unavailable, not invented.
let selStale = TrackSurfaceSelection(videoStreamIndex: 9, audioStreamIndex: 1)
var idsT10 = TrackSurfaceIDs()
let snapStale = try! TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                        selection: selStale, ids: &idsT10).get()
check("T10 stale video fact is typed noSelection",
      snapStale.currentTrack(.video) == .failure(.noSelection(.video)))
check("T11 unknown field refused typed",
      snap.currentTrackField(.video, "demux-zorp") == .failure(.unknownProperty("demux-zorp")))
check("T12 image on audio entry refused typed, not false",
      snap.currentTrackField(.audio, "image") == .failure(.unknownProperty("image on audio")))

// I-series: image is a fact-or-unavailable tri-state (architect ruling
// Nov24), albumart stays the known Bool disposition.
check("I1 image without a fed fact is typed fieldUnavailable, not false",
      snap.videoImage() == .failure(.fieldUnavailable("image")),
      "\(snap.videoImage())")
check("I2 field access agrees with the tri-state",
      snap.currentTrackField(.video, "image") == .failure(.fieldUnavailable("image")))
var idsI3 = TrackSurfaceIDs()
let snapKnownFalse = try! TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                             selection: sel0, ids: &idsI3,
                                             selectedVideoIsStillImage: false).get()
check("I3 known non-still fact answers false",
      (try? snapKnownFalse.videoImage().get()) == false)
var idsI4 = TrackSurfaceIDs()
let picTracks = [t(0, .video, "mjpeg", pic: true), t(1, .audio, "aac")]
let picSel = TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: 1)
let snapKnownTrue = try! TrackSurface.build(tracks: picTracks, sidecars: [],
                                            selection: picSel, ids: &idsI4,
                                            selectedVideoIsStillImage: true).get()
check("I4 known still fact answers true, albumart known true",
      (try? snapKnownTrue.videoImage().get()) == true
        && (try? snapKnownTrue.videoAlbumArt().get()) == true)
var idsI5 = TrackSurfaceIDs()
let picNoFact = try! TrackSurface.build(tracks: picTracks, sidecars: [],
                                        selection: picSel, ids: &idsI5).get()
check("I5 attached picture WITHOUT a still fact: albumart true, image unavailable",
      (try? picNoFact.videoAlbumArt().get()) == true
        && picNoFact.videoImage() == .failure(.fieldUnavailable("image")))
check("I6 image/albumart never leak onto non-video entries",
      snap.trackList.allSatisfy { $0.type == .video || ($0.isImage == nil && !$0.isAlbumArt) })

// V-series: subtitle selection validation (CAP-subtitle-track-switch).
check("V1 sidecar path selection resolves to its entry",
      (try? TrackSurface.validateSubSelection(containerIndex: nil, sidecarPath: "/m/movie.tr.srt", in: snap).get())?.id == 4)
check("V2 embedded text sub selection resolves to its entry",
      (try? TrackSurface.validateSubSelection(containerIndex: 3, sidecarPath: nil, in: snap).get())?.containerIndex == 3)
check("V3 bitmap sub selection is typed bitmap refusal, distinct from text",
      TrackSurface.validateSubSelection(containerIndex: 4, sidecarPath: nil, in: snap)
        == .failure(.bitmapSubtitleNotTextSelectable(4)))
check("V4 absent embedded index is typed trackAbsent",
      TrackSurface.validateSubSelection(containerIndex: 9, sidecarPath: nil, in: snap)
        == .failure(.trackAbsent(.sub, 9)))
check("V5 undiscovered sidecar path refused typed",
      TrackSurface.validateSubSelection(containerIndex: nil, sidecarPath: "/m/nope.srt", in: snap)
        == .failure(.sidecarNotDiscovered("/m/nope.srt")))
var idsV6 = TrackSurfaceIDs()
let snapASS = try! TrackSurface.build(tracks: tracks, sidecars: [s("/m/movie.ass", nil, "ass")],
                                      selection: sel0, ids: &idsV6).get()
check("V6 ass sidecar selection refused typed (mirrors SubtitleSidecarPlan)",
      TrackSurface.validateSubSelection(containerIndex: nil, sidecarPath: "/m/movie.ass", in: snapASS)
        == .failure(.unsupportedSidecarFormat("ass")))
check("V7 empty request refused typed",
      TrackSurface.validateSubSelection(containerIndex: nil, sidecarPath: nil, in: snap)
        == .failure(.unknownProperty("sub selection needs a target")))

// D-series: duplicate/ambiguous rejection (architect ruling Nov24).
var idsD1 = TrackSurfaceIDs()
check("D1 duplicate canonical sidecar path refuses the build typed",
      TrackSurface.build(tracks: tracks,
                         sidecars: [s("/m/movie.srt", nil, "srt"), s("/m/movie.srt", "tr", "srt")],
                         selection: sel0, ids: &idsD1)
        == .failure(.duplicateSidecarPath("/m/movie.srt")))
check("D2 request with BOTH container index and sidecar path is ambiguous, refused",
      TrackSurface.validateSubSelection(containerIndex: 3, sidecarPath: "/m/movie.srt", in: snap)
        == .failure(.ambiguousSubSelectionRequest))
let twoSelected = TrackSurfaceSnapshot(trackList: [
    TrackListEntry(id: 1, type: .sub, codec: "subrip", language: nil, title: nil,
                   isDefault: false, isSelected: true, mainSelection: 0,
                   isExternal: true, externalFilename: "/m/a.srt",
                   isImage: nil, isAlbumArt: false, containerIndex: nil),
    TrackListEntry(id: 2, type: .sub, codec: "subrip", language: "tr", title: nil,
                   isDefault: false, isSelected: true, mainSelection: 0,
                   isExternal: true, externalFilename: "/m/b.srt",
                   isImage: nil, isAlbumArt: false, containerIndex: nil),
])
check("D3 two selected subs is typed ambiguousSelection, never first-wins",
      twoSelected.currentTrack(.sub) == .failure(.ambiguousSelection(.sub)))
var idsX1 = TrackSurfaceIDs()
check("X1 duplicate container index refuses build typed",
      TrackSurface.build(tracks: [t(0, .video, "h264"), t(0, .audio, "aac")], sidecars: [],
                         selection: sel0, ids: &idsX1) == .failure(.duplicateContainerIndex(0)))

// G-series: async publish controls (wiring ruling Nov24). The suspended-
// descriptor fence: superseded by audio replacement, source adoption,
// sidecar replaceSource (SAME object), decoder swap, sidecar owner swap
// or close -> stale, no publish; untouched capture -> live. Plus the
// change-only emission gate.
let decO = FenceOwner(), audO = FenceOwner(), sideO = FenceOwner()
let baseFence = TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                  audioOwner: ObjectIdentifier(audO),
                                  sidecarOwner: ObjectIdentifier(sideO),
                                  sidecarSourcePath: "/v/a.srt")
check("G1 untouched capture is live", baseFence.isCurrent(baseFence))
check("G2 source adoption (epoch moved) is stale",
      !baseFence.isCurrent(TrackSurfaceFence(sourceEpoch: 8, decoderOwner: ObjectIdentifier(decO),
                                             audioOwner: ObjectIdentifier(audO),
                                             sidecarOwner: ObjectIdentifier(sideO),
                                             sidecarSourcePath: "/v/a.srt")))
check("G3 same-object sidecar replaceSource (path moved) is stale",
      !baseFence.isCurrent(TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                             audioOwner: ObjectIdentifier(audO),
                                             sidecarOwner: ObjectIdentifier(sideO),
                                             sidecarSourcePath: "/v/b.srt")))
let audO2 = FenceOwner()
check("G4 audio replacement (owner swap) is stale",
      !baseFence.isCurrent(TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                             audioOwner: ObjectIdentifier(audO2),
                                             sidecarOwner: ObjectIdentifier(sideO),
                                             sidecarSourcePath: "/v/a.srt")))
let decO2 = FenceOwner()
check("G5 prepared video replacement (decoder swap) is stale",
      !baseFence.isCurrent(TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO2),
                                             audioOwner: ObjectIdentifier(audO),
                                             sidecarOwner: ObjectIdentifier(sideO),
                                             sidecarSourcePath: "/v/a.srt")))
let sideO2 = FenceOwner()
check("G6 sidecar owner swap is stale",
      !baseFence.isCurrent(TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                             audioOwner: ObjectIdentifier(audO),
                                             sidecarOwner: ObjectIdentifier(sideO2),
                                             sidecarSourcePath: "/v/a.srt")))
check("G7 close (no current capture) is stale", !baseFence.isCurrent(nil))
let remoteFence = TrackSurfaceFence(sourceEpoch: 9, decoderOwner: ObjectIdentifier(decO),
                                    audioOwner: ObjectIdentifier(audO))
// ABA: replaceSource A->B->A under one await returns the SAME path,
// owner and epoch; only the monotonic revision stales the publish
// (architect ruling Nov24). Seeks bump nothing here.
let abaFence = TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                 audioOwner: ObjectIdentifier(audO),
                                 sidecarOwner: ObjectIdentifier(sideO),
                                 sidecarSourcePath: "/v/a.srt", sidecarSourceRevision: 41)
let abaBack = TrackSurfaceFence(sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO),
                                audioOwner: ObjectIdentifier(audO),
                                sidecarOwner: ObjectIdentifier(sideO),
                                sidecarSourcePath: "/v/a.srt", sidecarSourceRevision: 43)
check("G14 ABA same-path reload is stale via revision", !abaFence.isCurrent(abaBack))
check("G15 same path AND same revision is live", abaFence.isCurrent(TrackSurfaceFence(
      sourceEpoch: 7, decoderOwner: ObjectIdentifier(decO), audioOwner: ObjectIdentifier(audO),
      sidecarOwner: ObjectIdentifier(sideO), sidecarSourcePath: "/v/a.srt", sidecarSourceRevision: 41)))
check("G8 remote open (nil sidecar fields) live when untouched",
      remoteFence.isCurrent(TrackSurfaceFence(sourceEpoch: 9, decoderOwner: ObjectIdentifier(decO),
                                              audioOwner: ObjectIdentifier(audO))))
// Emission gate: change-only, including to and from unavailable.
var idsG = TrackSurfaceIDs()
guard case .success(let snapG1) = TrackSurface.build(tracks: [t(0, .video, "h264"), t(1, .audio, "aac")], sidecars: [],
                                                     selection: TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: 1),
                                                     ids: &idsG) else {
    check("G9 build succeeds", false); exit(1)
}
check("G9 equal snapshot never re-emits", !TrackSurfaceEmission.shouldEmit(previous: snapG1, next: snapG1))
var idsG2 = TrackSurfaceIDs()
guard case .success(let snapG2) = TrackSurface.build(tracks: [t(0, .video, "h264"), t(1, .audio, "aac")], sidecars: [],
                                                     selection: TrackSurfaceSelection(videoStreamIndex: 0, audioStreamIndex: nil),
                                                     ids: &idsG2) else {
    check("G10 build succeeds", false); exit(1)
}
check("G10 changed selection emits", TrackSurfaceEmission.shouldEmit(previous: snapG1, next: snapG2))
check("G11 unavailable -> live emits", TrackSurfaceEmission.shouldEmit(previous: nil, next: snapG1))
check("G12 live -> unavailable emits", TrackSurfaceEmission.shouldEmit(previous: snapG1, next: nil))
check("G13 unavailable -> unavailable stays quiet", !TrackSurfaceEmission.shouldEmit(previous: nil, next: nil))

// H-series: stale epoch/owner custody. The acceptance fence (isSourceCurrent) and the leg fence (isCurrent) are separate custodies; each field below is moved alone, then in combination.
func hf(epoch: UInt64 = 7, dec: FenceOwner? = decO, aud: FenceOwner? = audO, side: FenceOwner? = sideO,
        path: String? = "/v/a.srt", rev: UInt64 = 41) -> TrackSurfaceFence {
    TrackSurfaceFence(sourceEpoch: epoch, decoderOwner: dec.map { ObjectIdentifier($0) },
                      audioOwner: aud.map { ObjectIdentifier($0) }, sidecarOwner: side.map { ObjectIdentifier($0) },
                      sidecarSourcePath: path, sidecarSourceRevision: rev)
}
let hBase = hf()
check("H1 decoder swap: source fence holds, leg fence stale", hBase.isSourceCurrent(hf(dec: FenceOwner())) && !hBase.isCurrent(hf(dec: FenceOwner())))
check("H2 audio owner nil (closed leg): source fence holds, leg fence stale", hBase.isSourceCurrent(hf(aud: nil)) && !hBase.isCurrent(hf(aud: nil)))
check("H3 epoch moved with SAME owners: both fences stale", !hBase.isSourceCurrent(hf(epoch: 8)) && !hBase.isCurrent(hf(epoch: 8)))
check("H4 epoch moved back (7->8->7) with a revision bump is stale", !hBase.isSourceCurrent(hf(epoch: 7, rev: 43)))
check("H5 sidecar owner present -> nil is stale", !hBase.isSourceCurrent(hf(side: nil, path: nil)))
check("H6 sidecar owner nil -> present is stale", !hf(side: nil, path: nil).isSourceCurrent(hBase))
check("H7 path nil -> value with same owner is stale", !hf(path: nil).isSourceCurrent(hBase))
check("H8 revision wrap: UInt64.max captured, 0 now is stale", !hf(rev: UInt64.max).isSourceCurrent(hf(rev: UInt64.max &+ 1)))
check("H9 everything moved at once is stale", !hBase.isSourceCurrent(hf(epoch: 9, dec: FenceOwner(), aud: FenceOwner(), side: FenceOwner(), path: "/v/z.srt", rev: 99)))
check("H10 remote capture (nil sidecar fields) vs sidecar appearing is stale", !hf(side: nil, path: nil, rev: 0).isSourceCurrent(hf(rev: 0)))
check("H11 nil now is stale for both fences", !hBase.isSourceCurrent(nil) && !hBase.isCurrent(nil))
check("H12 a fence equals itself in both custodies", hBase.isSourceCurrent(hBase) && hBase.isCurrent(hBase))

// K-series: TrackSurfaceCommit.path, full cartesian over slot x outcome x state. Slot is a local stand-in for SubtitleController.Slot (generic helper, same Equatable contract).
enum KSlot: Equatable { case primary, secondary }
func kf(_ epoch: UInt64 = 7, _ side: FenceOwner? = sideO, _ path: String? = "/v/a.srt", _ rev: UInt64 = 41) -> TrackSurfaceFence {
    TrackSurfaceFence(sourceEpoch: epoch, decoderOwner: ObjectIdentifier(decO), audioOwner: ObjectIdentifier(audO),
                      sidecarOwner: side.map { ObjectIdentifier($0) }, sidecarSourcePath: path, sidecarSourceRevision: rev)
}
let kCaptured = kf()
let kStates: [(String, TrackSurfaceFence?, TrackSurfaceFence?, Bool, Bool, Bool)] = [
    ("live", kCaptured, kf(), false, false, true),
    ("torn", kCaptured, kf(), true, false, false),
    ("fenced", kCaptured, kf(), false, true, false),
    ("epochMoved", kCaptured, kf(8), false, false, false),
    ("pathMoved", kCaptured, kf(7, sideO, "/v/b.srt"), false, false, false),
    ("abaRevision", kCaptured, kf(7, sideO, "/v/a.srt", 43), false, false, false),
    ("ownerSwap", kCaptured, kf(7, FenceOwner()), false, false, false),
    ("closed(nowNil)", kCaptured, nil, false, false, false),
    ("noCapture", nil, kf(), false, false, false),
]
let kOutcomes: [(String, String?, KSlot?, Bool)] = [   // name, path, slot, selectedPrimary
    ("selected.primary", "/v/a.srt", .primary, true),
    ("selected.secondary", "/v/a.srt", .secondary, false),
    ("refused", nil, nil, false),
]
var kCount = 0
for (sn, cap, now, torn, fenced, live) in kStates {
    for (on, p, slot, prim) in kOutcomes {
        let got = TrackSurfaceCommit.path(selectedPath: p, slot: slot, requiredSlot: KSlot.primary,
                                          captured: cap, now: now, tornDown: torn, fenced: fenced)
        let want: String? = (prim && live) ? "/v/a.srt" : nil
        check("K \(on) x \(sn)", got == want); kCount += 1
    }
}
check("K cartesian count is 27", kCount == 27)
check("K slot omitted (nil slot with a path) never commits",
      TrackSurfaceCommit.path(selectedPath: "/v/a.srt", slot: KSlot?.none, requiredSlot: KSlot.primary, captured: kCaptured, now: kf(), tornDown: false, fenced: false) == nil)

// F-series: REAL container through MediaInventory (fixtures as in
// media-inventory-tests), proving the mirror shape on actual avformat data.
// No still-image fact exists at this layer: image must read unavailable.
let root = ProcessInfo.processInfo.environment["GORAV_REPO"] ?? FileManager.default.currentDirectoryPath
let pins = [URL(fileURLWithPath: root)]
do {
    let inv = try MediaInventory.load(path: root + "/fixtures/e1-h264-aac-10s.mp4", pinnedRoots: pins)
    let mirrored = inv.tracks.compactMap { tr -> TrackSurfaceContainerTrack? in
        let kind: TrackSurfaceKind
        switch tr.kind {
        case .video: kind = .video
        case .audio: kind = .audio
        case .subtitle: kind = .sub
        default: return nil // data/other kinds stay out of the mpv-shaped list
        }
        return TrackSurfaceContainerTrack(index: tr.index, kind: kind, codec: tr.codec,
                                          language: tr.language, title: tr.title,
                                          isDefault: tr.isDefault, isAttachedPicture: tr.isAttachedPicture)
    }
    let vFirst = inv.tracks.first { $0.kind == .video }?.index
    let aFirst = inv.tracks.first { $0.kind == .audio }?.index
    var idsF = TrackSurfaceIDs()
    let snapF = try TrackSurface.build(tracks: mirrored, sidecars: [],
                                       selection: TrackSurfaceSelection(videoStreamIndex: vFirst,
                                                                        audioStreamIndex: aFirst),
                                       ids: &idsF).get()
    check("F1 real mp4: two entries", snapF.trackList.count == 2, "\(snapF.trackList)")
    check("F2 real mp4: current-tracks/video/id 1, codec h264",
          (try? snapF.currentTrackID(.video).get()) == 1
            && (try? snapF.currentTrackCodec(.video).get()) == "h264")
    check("F3 real mp4: albumart false (known), image typed unavailable (no fact)",
          (try? snapF.videoAlbumArt().get()) == false
            && snapF.videoImage() == .failure(.fieldUnavailable("image")))
    check("F4 real mp4: current-tracks/audio codec aac",
          (try? snapF.currentTrackCodec(.audio).get()) == "aac")
    check("F5 real mp4: no subtitle is typed noSelection",
          snapF.currentTrackID(.sub) == .failure(.noSelection(.sub)))
} catch {
    check("F1 real mp4 load threw", false, "\(error)")
}
do {
    let inv = try MediaInventory.load(path: root + "/fixtures/tone-48k.wav", pinnedRoots: pins)
    let mirrored = inv.tracks.compactMap { tr -> TrackSurfaceContainerTrack? in
        tr.kind == .audio
            ? TrackSurfaceContainerTrack(index: tr.index, kind: .audio, codec: tr.codec,
                                         language: tr.language, title: tr.title,
                                         isDefault: tr.isDefault, isAttachedPicture: tr.isAttachedPicture)
            : nil
    }
    var idsW = TrackSurfaceIDs()
    let snapW = try TrackSurface.build(tracks: mirrored, sidecars: [],
                                       selection: TrackSurfaceSelection(audioStreamIndex: mirrored.first?.index),
                                       ids: &idsW).get()
    check("F6 wav: audio-only, current-tracks/video typed noSelection",
          snapW.currentTrack(.video) == .failure(.noSelection(.video)))
    check("F7 wav: current-tracks/audio/id 1 codec pcm_s16le",
          (try? snapW.currentTrackID(.audio).get()) == 1
            && (try? snapW.currentTrackCodec(.audio).get()) == "pcm_s16le")
} catch {
    check("F6 wav load threw", false, "\(error)")
}

print(failures == 0 ? "track-surface-tests: all pass" : "track-surface-tests: \(failures) FAIL")
exit(failures == 0 ? 0 : 1)
