// selection-owner-tests/main.swift
// Tests that SubtitleSidecarSession decides selection and the session publishes only the owner's accepted outcome.
// Uses: Foundation, GorAVPlaybackCore, GorAVSubtitles
// Engine: gorav
import Foundation

// selection-owner-tests: the real SubtitleSidecarSession owner decides
// selection; the Session publishes only the owner's ACCEPTED outcome.
// Regression for: a refused request must never supersede a valid pending
// selection, and displayed state must agree with the published surface.

var passed = 0, failed = 0
func check(_ l: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(l)") } }

let dir = NSTemporaryDirectory() + "selection-owner-\(getpid())/"
try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
func file(_ n: String, _ body: String) throws -> String {
    let p = dir + n; try body.write(toFile: p, atomically: true, encoding: .utf8)
    return URL(fileURLWithPath: p).standardizedFileURL.resolvingSymlinksInPath().path
}
let video = try file("film.mkv", "x")
let srtA = try file("film.srt", "1\n00:00:00,000 --> 00:00:10,000\ncue A\n")
let srtB = try file("film.zz.srt", "1\n00:00:00,000 --> 00:00:10,000\ncue B\n")

@MainActor func surface(committed: String?, owner: SubtitleSidecarSession) -> TrackSurfaceSnapshot? {
    var ids = TrackSurfaceIDs()
    let tracks = [TrackSurfaceContainerTrack(index: 0, kind: .video, codec: "h264", language: nil, title: nil, isDefault: true, isAttachedPicture: false)].compactMap { $0 }
    let sidecars = owner.candidates.compactMap { TrackSurfaceSidecar(path: $0.path, tag: $0.tag, format: $0.format) }
    if case .success(let s) = TrackSurface.build(tracks: tracks, sidecars: sidecars,
        selection: TrackSurfaceSelection(videoStreamIndex: 0, subtitleSidecarPath: committed), ids: &ids) { return s }
    return nil
}
@MainActor func selectedSubPath(_ s: TrackSurfaceSnapshot?) -> String? {
    guard let s, case .success(let e) = s.currentTrack(.sub) else { return nil }
    return e.externalFilename
}
func cueText(_ t: SubtitleTrack.Track?) -> String? { t?.cues.first?.text }

@MainActor func run() async {
    // Case 1: valid pending A, refused B (notDiscovered), then A completes.
    let gateA = Gate()
    let loader: SubtitleSidecarSession.Loader = { path in
        if path == srtA { await gateA.wait() }
        return try SubtitleTrack.load(path: path)
    }
    let o1 = SubtitleSidecarSession(session: 1, emit: { _ in }, loader: loader)
    check("c1.source", o1.replaceSource(path: video) == nil)
    async let pendingA = o1.select(path: srtA, slot: .primary)
    await Task.yield()
    let refusedB = await o1.select(path: dir + "missing.srt", slot: .primary)
    check("c1.refusedB.notDiscovered", refusedB == .refused(.notDiscovered))
    await gateA.release()
    let outA = await pendingA
    check("c1.A.stillSelected", outA == .selected(path: srtA, slot: .primary))
    var committed: String? = nil
    if case .selected(let p, .primary) = outA { committed = p }   // Session rule: publish accepted outcome
    check("c1.displayed==A", cueText(o1.controller.primary) == "cue A")
    check("c1.surface==committed==A", selectedSubPath(surface(committed: committed, owner: o1)) == srtA && committed == srtA)

    // Case 2: two valid same-slot selections out of order: older is stale, newer wins.
    let gate2 = Gate()
    let loader2: SubtitleSidecarSession.Loader = { path in
        if path == srtA { await gate2.wait() }
        return try SubtitleTrack.load(path: path)
    }
    let o2 = SubtitleSidecarSession(session: 2, emit: { _ in }, loader: loader2)
    _ = o2.replaceSource(path: video)
    async let olderA = o2.select(path: srtA, slot: .primary)
    await Task.yield()
    let newerB = await o2.select(path: srtB, slot: .primary)
    await gate2.release()
    let oldOut = await olderA
    check("c2.newerB.selected", newerB == .selected(path: srtB, slot: .primary))
    check("c2.olderA.stale", oldOut == .refused(.staleCompletion))
    var committed2: String? = nil
    for o in [newerB, oldOut] { if case .selected(let p, .primary) = o { committed2 = p } }
    check("c2.displayed==B", cueText(o2.controller.primary) == "cue B")
    check("c2.surface==committed==B", selectedSubPath(surface(committed: committed2, owner: o2)) == srtB && committed2 == srtB)

    // Case 3: pending autoload (loadExactPrimary = film.srt) vs refused explicit request.
    let gate3 = Gate()
    let loader3: SubtitleSidecarSession.Loader = { path in
        if path == srtA { await gate3.wait() }
        return try SubtitleTrack.load(path: path)
    }
    let o3 = SubtitleSidecarSession(session: 3, emit: { _ in }, loader: loader3)
    _ = o3.replaceSource(path: video)
    async let pendingAuto = o3.loadExactPrimary()
    await Task.yield()
    let refusedExplicit = await o3.select(path: dir + "nope.srt", slot: .primary)
    await gate3.release()
    let autoOut = await pendingAuto
    check("c3.refused", refusedExplicit == .refused(.notDiscovered))
    check("c3.auto.selected", autoOut == .selected(path: srtA, slot: .primary))
    var committed3: String? = nil
    if case .selected(let p, .primary) = autoOut { committed3 = p }
    check("c3.surface==displayed", selectedSubPath(surface(committed: committed3, owner: o3)) == srtA && cueText(o3.controller.primary) == "cue A")

    // Case 4: reset keeps primary (owner semantics); committed path stays valid.
    o3.reset()
    check("c4.reset.keepsPrimary", cueText(o3.controller.primary) == "cue A")
    check("c4.surface.unchanged", selectedSubPath(surface(committed: committed3, owner: o3)) == srtA)
}
await run()
// ---- Fence split: audio-owner change must not discard an accepted selection.
do {
    let aud1 = NSObject(), aud2 = NSObject(), dec = NSObject(), sc = NSObject()
    func f(audio: NSObject, path: String = "/v/film.mkv", rev: UInt64 = 1, epoch: UInt64 = 7, side: NSObject = sc) -> TrackSurfaceFence {
        TrackSurfaceFence(sourceEpoch: epoch, decoderOwner: ObjectIdentifier(dec), audioOwner: ObjectIdentifier(audio),
                          sidecarOwner: ObjectIdentifier(side), sidecarSourcePath: path, sidecarSourceRevision: rev)
    }
    let captured = f(audio: aud1)
    // simulated audio-owner change while real owner's A is pending
    let afterAudioSwap = f(audio: aud2)
    check("fence.audioSwap.sourceStillCurrent", captured.isSourceCurrent(afterAudioSwap))
    check("fence.audioSwap.legFenceStale", !captured.isCurrent(afterAudioSwap))
    check("fence.replaceSource.pathMoves.sourceStale", !captured.isSourceCurrent(f(audio: aud1, path: "/v/other.mkv")))
    check("fence.revisionBump.sourceStale", !captured.isSourceCurrent(f(audio: aud1, rev: 2)))
    check("fence.epoch.sourceStale", !captured.isSourceCurrent(f(audio: aud1, epoch: 8)))
    check("fence.sidecarOwnerSwap.sourceStale", !captured.isSourceCurrent(f(audio: aud1, side: NSObject())))
    check("fence.nilNow.stale", !captured.isSourceCurrent(nil))
}

// Real owner pending A + simulated audio-owner change: accepted A is recorded under the
// source fence, then the surface republishes with the committed path (leg fence is separate).
@MainActor func audioSwapCase() async {
    let gate = Gate()
    let loader: SubtitleSidecarSession.Loader = { path in
        if path == srtA { await gate.wait() }
        return try SubtitleTrack.load(path: path)
    }
    let o = SubtitleSidecarSession(session: 9, emit: { _ in }, loader: loader)
    _ = o.replaceSource(path: video)
    let sc = ObjectIdentifier(o)
    // Build fences with a movable audio owner token.
    let tokenA = NSObject(), tokenB = NSObject()
    var currentAudio: NSObject = tokenA
    func live() -> TrackSurfaceFence {
        TrackSurfaceFence(sourceEpoch: 1, decoderOwner: nil, audioOwner: ObjectIdentifier(currentAudio),
                          sidecarOwner: sc, sidecarSourcePath: o.sourcePath, sidecarSourceRevision: 1)
    }
    let captured = live()
    async let pending = o.select(path: srtA, slot: .primary)
    await Task.yield()
    currentAudio = tokenB                      // audio owner replaced under the await
    await gate.release()
    let out = await pending
    var committed: String? = nil
    // New Session rule: source fence decides acceptance.
    if case .selected(let p, .primary) = out, captured.isSourceCurrent(live()) { committed = p }
    // Old rule (full fence) would have discarded it:
    let oldRuleCommits = captured.isCurrent(live())
    check("audioSwap.owner.acceptedA", out == .selected(path: srtA, slot: .primary))
    check("audioSwap.oldFullFenceWouldDiscard", !oldRuleCommits)
    check("audioSwap.committed==A", committed == srtA)
    check("audioSwap.surface==displayed", selectedSubPath(surface(committed: committed, owner: o)) == srtA && cueText(o.controller.primary) == "cue A")
}
await audioSwapCase()

// ---- Custody cases a/b/c/f: real SubtitleSidecarSession + fence + TrackSurfaceCommit.path (test-only, no product code).
/// A missed handshake is a recorded FAIL (never a hang).
@MainActor func entered(_ g: CustodyGate, _ name: String) async { if !(await g.awaitEntered()) { check("handshake.\(name).loaderEntered", false) } }
actor CustodyGate {
    private var opened = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var entries = 0
    /// Called by the loader BEFORE it blocks: proof the select reached the real loader await.
    func enter() { entries += 1 }
    /// Bounded wait (5 s) until `count` loaders have entered. On timeout it opens the gate so no pending select hangs, and returns false.
    func awaitEntered(_ count: Int = 1) async -> Bool {
        for _ in 0..<500 { if entries >= count { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
        release(); return false
    }
    func wait() async { if opened { return }; await withCheckedContinuation { waiters.append($0) } }
    func release() { opened = true; let w = waiters; waiters = []; w.forEach { $0.resume() } }
}
let video2 = try file("other.mkv", "y")
@MainActor func commitPath(_ out: SubtitleSidecarSelection, captured: TrackSurfaceFence?, now: TrackSurfaceFence?) -> String? {
    var p: String?; var sl: SubtitleController.Slot?
    if case .selected(let path, let slot) = out { p = path; sl = slot }
    return TrackSurfaceCommit.path(selectedPath: p, slot: sl, requiredSlot: .primary, captured: captured, now: now, tornDown: false, fenced: false)
}
@MainActor func custodyCases() async {
    func fence(_ o: SubtitleSidecarSession?, rev: UInt64) -> TrackSurfaceFence? {
        guard let o else { return nil }
        return TrackSurfaceFence(sourceEpoch: 1, decoderOwner: nil, audioOwner: nil, sidecarOwner: ObjectIdentifier(o),
                                 sidecarSourcePath: o.sourcePath, sidecarSourceRevision: rev)
    }
    func owner(_ gate: CustodyGate) -> SubtitleSidecarSession {
        let loader: SubtitleSidecarSession.Loader = { path in
            if path == srtA { await gate.enter(); await gate.wait() }
            return try SubtitleTrack.load(path: path)
        }
        let o = SubtitleSidecarSession(session: 11, emit: { _ in }, loader: loader)
        _ = o.replaceSource(path: video)
        return o
    }
    // a: same-object replaceSource under the await moves the path: nothing commits.
    let gA = CustodyGate(); let oA = owner(gA)
    let capA = fence(oA, rev: 1)
    async let pendA = oA.select(path: srtA, slot: .primary)
    await entered(gA, "gA")
    _ = oA.replaceSource(path: video2)
    await gA.release()
    let outA = await pendA
    check("custody.a.ownerRefusesStale", outA == .refused(.staleCompletion))   // replaceSource -> invalidateLoads (SubtitleSidecarSession.swift)
    check("custody.a.pathMoved.sourceStale", !(capA?.isSourceCurrent(fence(oA, rev: 1)) ?? false))
    check("custody.a.noCommit", commitPath(outA, captured: capA, now: fence(oA, rev: 2)) == nil)
    // b: ABA A->B->A restores the path; only the monotonic revision stales the commit.
    let gB = CustodyGate(); let oB = owner(gB)
    let capB = fence(oB, rev: 1)
    async let pendB = oB.select(path: srtA, slot: .primary)
    await entered(gB, "gB")
    _ = oB.replaceSource(path: video2)
    _ = oB.replaceSource(path: video)
    await gB.release()
    let outB = await pendB
    check("custody.b.ownerRefusesStaleOnABA", outB == .refused(.staleCompletion))   // owner's sourceRevision moved twice even though the path is back
    check("custody.b.pathRestored", oB.sourcePath == capB?.sidecarSourcePath)
    check("custody.b.withoutRevisionBumpPathAloneIsBlind", capB?.isSourceCurrent(fence(oB, rev: 1)) == true)
    check("custody.b.revisionBumpStales", commitPath(outB, captured: capB, now: fence(oB, rev: 3)) == nil)
    // c: a non-primary slot selection never commits, even with a live fence.
    let gC = CustodyGate(); let oC = owner(gC)
    await gC.release()
    let capC = fence(oC, rev: 1)
    let outC = await oC.select(path: srtA, slot: .secondary)
    check("custody.c.secondary.ownerSelectsSecondary", outC == .selected(path: srtA, slot: .secondary))
    check("custody.c.secondary.noCommit", commitPath(outC, captured: capC, now: fence(oC, rev: 1)) == nil)
    let outC2 = await oC.select(path: srtA, slot: .primary)
    check("custody.c.primary.commits", commitPath(outC2, captured: capC, now: fence(oC, rev: 1)) == srtA)
    // f: close under a pending select: no current capture (nil now), nothing commits; later select is refused closed.
    let gF = CustodyGate(); let oF = owner(gF)
    let capF = fence(oF, rev: 1)
    async let pendF = oF.select(path: srtA, slot: .primary)
    await entered(gF, "gF")
    oF.close()
    await gF.release()
    let outF = await pendF
    check("custody.f.close.ownerRefusesStale", outF == .refused(.staleCompletion))   // close() -> invalidateLoads
    check("custody.f.close.noCommit", commitPath(outF, captured: capF, now: nil) == nil)
    let afterClose = await oF.select(path: srtA, slot: .primary)
    check("custody.f.afterClose.refused", afterClose == .refused(.closed))
}
await custodyCases()

// ---- Race cases d/e/g/h: same-item reopen, task cancel, seek/reset invalidation, reconnect (new owner), overlapping selects.
// Owner-level only (real SubtitleSidecarSession + fence + TrackSurfaceCommit.path). The embedded Session wiring is NOT compiled here.
@MainActor func raceCases() async {
    func fence(_ o: SubtitleSidecarSession?, rev: UInt64) -> TrackSurfaceFence? {
        guard let o else { return nil }
        return TrackSurfaceFence(sourceEpoch: 1, decoderOwner: nil, audioOwner: nil, sidecarOwner: ObjectIdentifier(o),
                                 sidecarSourcePath: o.sourcePath, sidecarSourceRevision: rev)
    }
    func owner(_ gate: CustodyGate) -> SubtitleSidecarSession {
        let loader: SubtitleSidecarSession.Loader = { path in
            if path == srtA { await gate.enter(); await gate.wait() }
            return try SubtitleTrack.load(path: path)
        }
        let o = SubtitleSidecarSession(session: 11, emit: { _ in }, loader: loader)
        _ = o.replaceSource(path: video)
        return o
    }
    // d: same-item reopen (replaceSource with the SAME video path) under a pending select: path is identical, revision is the only witness.
    let gD = CustodyGate(); let oD = owner(gD)
    let capD = fence(oD, rev: 1)
    async let pendD = oD.select(path: srtA, slot: .primary)
    await entered(gD, "gD")
    _ = oD.replaceSource(path: video)
    await gD.release()
    let outD = await pendD
    check("race.d.sameItemReopen.ownerRefusesStale", outD == .refused(.staleCompletion))
    check("race.d.pathUnchanged", oD.sourcePath == capD?.sidecarSourcePath)
    check("race.d.noCommit", commitPath(outD, captured: capD, now: fence(oD, rev: 2)) == nil)
    check("race.d.reopenedOwnerStillSelectsFresh", await oD.select(path: srtA, slot: .primary) == .selected(path: srtA, slot: .primary))
    // e: Task cancel of a pending select, then reopen; the cancelled completion never commits, a fresh select after reopen does.
    let gE = CustodyGate(); let oE = owner(gE)
    let capE = fence(oE, rev: 1)
    let taskE = Task { @MainActor in await oE.select(path: srtA, slot: .primary) }
    await entered(gE, "gE")
    taskE.cancel()
    _ = oE.replaceSource(path: video)
    await gE.release()
    let outE = await taskE.value
    check("race.e.cancelThenReopen.ownerRefusesStale", outE == .refused(.staleCompletion))
    check("race.e.noCommit", commitPath(outE, captured: capE, now: fence(oE, rev: 2)) == nil)
    let gE2 = CustodyGate(); let oE2 = owner(gE2)
    let taskE2 = Task { @MainActor in await oE2.select(path: srtA, slot: .primary) }
    await entered(gE2, "gE2")
    taskE2.cancel()
    await gE2.release()
    let outE2 = await taskE2.value
    check("race.e2.cancelOnly.ownerRefusesStale", outE2 == .refused(.staleCompletion))
    // g: seek and reset are reconnect-class invalidations at owner level: a pending select does not commit across them.
    let gG = CustodyGate(); let oG = owner(gG)
    async let pendG = oG.select(path: srtA, slot: .primary)
    await entered(gG, "gG")
    oG.seekBegan()
    await gG.release()
    check("race.g.seekBegan.ownerRefusesStale", await pendG == .refused(.staleCompletion))
    let gG2 = CustodyGate(); let oG2 = owner(gG2)
    async let pendG2 = oG2.select(path: srtA, slot: .primary)
    await entered(gG2, "gG2")
    oG2.reset()
    await gG2.release()
    check("race.g.reset.ownerRefusesStale", await pendG2 == .refused(.staleCompletion))
    // r: reconnect = a NEW owner object for the same path. The old capture can never be current against the new owner (identity), even with equal path and revision.
    let gR = CustodyGate(); let oOld = owner(gR)
    let capOld = fence(oOld, rev: 1)
    let oNew = owner(gR)
    check("race.r.reconnect.sameRevisionSamePath", oOld.sourcePath == oNew.sourcePath)
    check("race.r.reconnect.oldCaptureNotCurrentOnNewOwner", !(capOld?.isSourceCurrent(fence(oNew, rev: 1)) ?? true))
    oOld.close()
    await gR.release()
    let outOldAfterClose = await oOld.select(path: srtA, slot: .primary)
    check("race.r.reconnect.oldOwnerClosedRefuses", outOldAfterClose == .refused(.closed))
    check("race.r.reconnect.newOwnerSelects", await oNew.select(path: srtA, slot: .primary) == .selected(path: srtA, slot: .primary))
    // h: overlapping same-slot selects: the older (gated) completion is stale, the newer wins.
    let gH = CustodyGate()
    let loaderH: SubtitleSidecarSession.Loader = { path in
        if path == srtA { await gH.enter(); await gH.wait() }
        return try SubtitleTrack.load(path: path)
    }
    let oH = SubtitleSidecarSession(session: 11, emit: { _ in }, loader: loaderH)
    _ = oH.replaceSource(path: video)
    async let first = oH.select(path: srtA, slot: .primary)
    await entered(gH, "gH")
    let second = await oH.select(path: srtB, slot: .primary)   // newer, ungated, same slot
    await gH.release()
    let firstOut = await first
    check("race.h.newerSelected", second == .selected(path: srtB, slot: .primary))
    check("race.h.olderGatedIsStale", firstOut == .refused(.staleCompletion))
    check("race.h.displayedIsNewer", cueText(oH.controller.primary) == "cue B")
}
await raceCases()


// ---- Click-time revalidation with the REAL owner's candidates and the typed offer book.
// clickCases (typed OfferBook click flow) removed in the product-compat variant: TrackSurfaceOfferBook is not in product TrackSurface.swift.


// ---- Session-wiring guard (source-order control, NOT compiled/run Session): the commit
// decision in selectSubtitle and the autoload task must use the source fence only.
do {
    let src = (try? String(contentsOfFile: "Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift", encoding: .utf8)) ?? ""
    check("wiring.sessionSourceReadable", !src.isEmpty)
    func body(after marker: String, upTo end: String) -> String {
        guard let a = src.range(of: marker), let b = src.range(of: end, range: a.upperBound..<src.endIndex) else { return "" }
        return String(src[a.upperBound..<b.lowerBound])
    }
    let sel = body(after: "public func selectSubtitle(path:", upTo: "public func setSubtitleDelay")
    check("wiring.select.usesCommitHelper", sel.contains("TrackSurfaceCommit.path(") && sel.contains("requiredSlot: .primary") && sel.contains("captured: fence"))
    check("wiring.select.noFullFenceForCommit", !sel.contains("fence?.isCurrent(") && !sel.contains("isCurrent(currentTrackSurfaceFence())"))
    check("wiring.select.republishesViaLegFence", sel.contains("republishTrackSurfaceFromCurrentLegs()"))
    check("wiring.select.commitBeforeRepublish", (sel.range(of: "committedSidecarPath = selected")?.lowerBound ?? sel.endIndex) < (sel.range(of: "republishTrackSurfaceFromCurrentLegs()")?.lowerBound ?? sel.startIndex))
    let auto = body(after: "subtitleLoadTask = Task { [weak self] in", upTo: "subtitleSidecar:")
    check("wiring.autoload.usesSourceFence", auto.contains("isSourceCurrent(self.currentTrackSurfaceFence())"))
    check("wiring.autoload.noFullFence", !auto.contains("fence?.isCurrent("))
    check("wiring.autoload.usesCommitHelper", auto.contains("TrackSurfaceCommit.path(") && auto.contains("requiredSlot: .primary") && auto.contains("captured: fence"))
    check("wiring.autoload.guardsTeardown", auto.contains("!self.tornDown, !self.fenced"))
    check("wiring.legPublish.fullFenceKept", src.contains("guard !tornDown, !fenced, fence.isCurrent(currentTrackSurfaceFence()) else { return false }"))
}

// EmbeddedVolumeState.resetAccepted (cleanupLegs): defaults, accepted nil, seal kept.
var v = EmbeddedVolumeState()
_ = v.set(level: 0.3, muted: true, apply: { _ in true })
check("v.before", v.acceptedState != nil && v.muted && v.rememberedLevel == 0.3)
v.resetAccepted()
check("v.reset", v.acceptedState == nil && v.rememberedLevel == 1.0 && !v.muted && !v.isSealed)
v.seal(); v.resetAccepted()
check("v.keepsSeal", v.isSealed && v.setLevel(0.5, apply: { _ in true }) == .refusedSealed)
print("selection-owner-tests: \(passed) PASS, \(failed) FAIL")
exit(failed == 0 ? 0 : 1)
