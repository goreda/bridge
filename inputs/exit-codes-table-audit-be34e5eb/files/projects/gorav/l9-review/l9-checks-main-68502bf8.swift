// L9 interface regression suite r3 (architect r2 findings 1-7 + harness review):
// race/adversarial tests with EXACT identities and counts. Mock evidence only:
// no native pixel acceptance, MockDisplay is not a real backend (labeled).
import Foundation
#if canImport(Glibc)
import Glibc
#endif
import GorAVPlaybackCore
import GorAVFFmpegAdapter
import GorAVPhotonInterface

var failures = 0
func check(_ name: String, _ cond: Bool) { print("\(cond ? "PASS" : "FAIL") \(name)"); if !cond { failures += 1 } }
func f(_ s: UInt64 = 1, _ g: UInt64 = 0, _ r: UInt64 = 0) -> PhotonFence { PhotonFence(session: s, segment: g, revision: r) }
func geo(_ rot: PhotonRotation = .r0, w: Int = 64, h: Int = 36, ow: Int? = nil, oh: Int? = nil,
         crop: PhotonCropRect? = nil, sar: Double = 1.0, prev: UInt64 = 0, fence: PhotonFence = f(),
         pf: String = "yuv420p") -> PhotonFrameGeometry? {
    PhotonFrameGeometry(fence: fence, presenterRevision: prev, sourceWidth: w, sourceHeight: h,
                        outputWidth: ow, outputHeight: oh, rotation: rot, crop: crop, sampleAspectRatio: sar,
                        pointsPerPixel: 1, ptsSeconds: 0, containerFPS: 25, pixelFormat: pf, color: .unknown)
}
func payload(peak: Double = 0.5) -> PhotonSceneFeedPayload {
    PhotonSceneFeedPayload(peak: peak, contrast: 0.3, noise: .classFlag(0.3), smoothPeak: 0.5, smoothContrast: 0.3,
                           smoothNoise: 0.3, fps: 25, color: .unknown, isCut: false,
                           baselinePbs: nil, baselineContrast: nil, cut: nil)
}
final class Counter: @unchecked Sendable { private let l = NSLock(); private var n = 0
    func add() { l.lock(); n += 1; l.unlock() }
    var count: Int { l.lock(); defer { l.unlock() }; return n } }
final class FenceLog: @unchecked Sendable { private let l = NSLock(); private var items: [(UInt64, UInt64)] = []
    func add(_ f: PhotonFence) { l.lock(); items.append((f.segment, f.revision)); l.unlock() }
    var values: [(UInt64, UInt64)] { l.lock(); defer { l.unlock() }; return items } }
actor Gate { private var open_ = false; private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async { if open_ { return }; await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in if open_ { c.resume() } else { waiters.append(c) } } }
    func open() { open_ = true; let w = waiters; waiters.removeAll(); w.forEach { $0.resume() } } }
struct ParkSink: PhotonSceneFeedSink { let gate: Gate; let log: FenceLog
    func onSceneFeed(_ feed: PhotonSceneFeed) async { await gate.wait(); log.add(feed.fence) } }
struct LogSink: PhotonSceneFeedSink { let log: FenceLog
    func onSceneFeed(_ feed: PhotonSceneFeed) async { log.add(feed.fence) } }

@main struct L9Checks {
    static func main() async {
        setbuf(stdout, nil)
        // ===== finding 1: lease quiescence - release DURING an in-flight read =====
        // sync-provider variant: provider blocks on a NSCondition gate, release() from another thread must
        // not return until the copy finished; snapshot must complete fully and THEN released state holds.
        do {
            let g = geo()!
            let cond = NSCondition(); var copyStarted = false; var mayFinish = false
            let providerCalls = Counter()
            let guard_ = try! PhotonLeaseGuard(observation: .testFixture(), geometry: g, fence: f()) { plane, maxBytes in
                providerCalls.add()
                cond.lock(); copyStarted = true; cond.signal()
                while !mayFinish { cond.wait() }
                cond.unlock()
                return Data(count: maxBytes)
            }
            let snapResult = LockedBox<PhotonPixelSnapshot?>()
            let snapThread = Thread { snapResult.set(try? guard_.snapshot(ptsSeconds: 0, color: .unknown)) }
            snapThread.start()
            cond.lock(); while !copyStarted { cond.wait() }; cond.unlock()   // copy now IN FLIGHT
            let releaseDone = Counter()
            let releaseThread = Thread { guard_.release(); releaseDone.add() }
            releaseThread.start()
            Thread.sleep(forTimeInterval: 0.15)
            check("release blocked during in-flight copy (quiescence)", releaseDone.count == 0)
            cond.lock(); mayFinish = true; cond.broadcast(); cond.unlock()
            snapThread.join(); releaseThread.join()
            check("release returned after copy drained", releaseDone.count == 1)
            check("in-flight snapshot completed fully", { if let outer = snapResult.get(), let snap = outer { return snap.planes.count == 3 }; return false }())
            check("provider called exactly 3 planes", providerCalls.count == 3)
            check("lease now released", guard_.currentState == .released)
            do { _ = try guard_.snapshot(ptsSeconds: 0, color: .unknown); check("post-release snapshot throws", false) }
            catch PhotonLeaseError.releasedLease { check("post-release snapshot throws", true) } catch { check("post-release snapshot throws", false) }
        }
        // ===== finding 2: checked extents, preflight budget, metadata required =====
        do {
            // extent overflow: rowBytes*rows overflows Int
            do { _ = try PhotonPlaneData(rowBytes: Int.max, rows: 2, bytes: Data(count: 4)); check("extent overflow throws", false) }
            catch PhotonSnapshotError.extentOverflow { check("extent overflow throws", true) } catch { check("extent overflow throws", false) }
            // preflight budget: provider must NOT run when preflight total exceeds budget
            let g = geo()!
            let providerRan = Counter()
            let guard_ = try! PhotonLeaseGuard(observation: .testFixture(), geometry: g, fence: f()) { _, maxBytes in providerRan.add(); return Data(count: maxBytes) }
            do { _ = try guard_.snapshot(ptsSeconds: 0, color: .unknown, budgetBytes: 100); check("preflight budget throws before provider", false) }
            catch PhotonSnapshotError.budgetExceeded { check("preflight budget throws before provider", providerRan.count == 0) } catch { check("preflight budget throws before provider", false) }
            // metadata mismatch (no defaults): observation rows != format-derived rows
            let bad = FrameObservation.testFixture(planes: [.plane(index: 0, rowBytes: 64, rows: 99),
                                                            .plane(index: 1, rowBytes: 32, rows: 18),
                                                            .plane(index: 2, rowBytes: 32, rows: 18)])
            let g2 = try! PhotonLeaseGuard(observation: bad, geometry: g, fence: f()) { _, m in Data(count: m) }
            do { _ = try g2.snapshot(ptsSeconds: 0, color: .unknown); check("metadata mismatch throws", false) }
            catch PhotonSnapshotError.metadataMismatch(let p, let fld) { check("metadata mismatch throws", p == 0 && fld == "rows") } catch { check("metadata mismatch throws", false) }
            // unsupported format
            let g3 = try! PhotonLeaseGuard(observation: .testFixture(pixelFormat: "monow"), geometry: geo(pf: "monow")!, fence: f()) { _, m in Data(count: m) }
            do { _ = try g3.snapshot(ptsSeconds: 0, color: .unknown); check("unsupported format throws", false) }
            catch PhotonSnapshotError.unsupportedFormat(let fmt) { check("unsupported format throws", fmt == "monow") } catch { check("unsupported format throws", false) }
        }
        // ===== finding 3: canonical allocator - future revision rejected, never rewritten =====
        do {
            var t = PhotonFenceTracker(session: 1)
            _ = try! t.issueRevision()                                            // current rev 1
            if case .failure(.unissuedRevision) = t.validateIssued(f(1, 0, 100)) { check("future revision unissued", true) } else { check("future revision unissued", false) }
            if case .failure(.staleRevision) = t.validateIssued(f(1, 0, 0)) { check("old revision stale", true) } else { check("old revision stale", false) }
            if case .success = t.validateIssued(f(1, 0, 1)) { check("latest issued accepted", true) } else { check("latest issued accepted", false) }
            try! t.advanceSegment()
            if case .success = t.validateIssued(f(1, 1, 0)) { check("post-seek segment accepted", true) } else { check("post-seek segment accepted", false) }
        }
        // ===== finding 4: bus purge after advanceSegment - EXACT delivered identities =====
        do {
            let bus = PhotonBoundedFeedBus(session: 1)
            let gate = Gate(); let log = FenceLog()
            _ = try! await bus.subscribe(ParkSink(gate: gate, log: log), policy: PhotonFeedPolicy(capacity: 8, overflow: .latestWins)!)
            let f1 = try! await bus.publish(payload())     // (seg0, rev1)
            _ = try! await bus.publish(payload())          // rev2 (queued)
            _ = try! await bus.publish(payload())          // rev3 (queued)
            try! await Task.sleep(nanoseconds: 50_000_000) // pump parked on f1
            try! await bus.advanceSegment()                // purge queued rev2/rev3
            let f4 = try! await bus.publish(payload())     // (seg1, rev1)
            _ = try! await bus.publish(payload())          // (seg1, rev2)
            await gate.open()
            try! await Task.sleep(nanoseconds: 200_000_000)
            let got = log.values
            // in-flight pre-seek f1 completes (quiescence choice, documented);
            // the 2 purged queued feeds are NEVER delivered; post-seek deliver in order
            check("purge: exact delivered identities", got.count == 3 && got[0] == (0, f1.fence.revision) && got[1] == (1, f4.fence.revision) && got[2] == (1, f4.fence.revision + 1))
            let st = await bus.stats
            check("purge: exactly 3 delivered of 5 published", st.delivered == 3 && st.published == 5)
        }
        // ===== finding 4b: in-flight unsubscribe barrier - exact application count =====
        do {
            let bus = PhotonBoundedFeedBus(session: 1)
            let gate = Gate(); let log = FenceLog()
            let tok = try! await bus.subscribe(ParkSink(gate: gate, log: log), policy: PhotonFeedPolicy(capacity: 8, overflow: .latestWins)!)
            _ = try! await bus.publish(payload())
            _ = try! await bus.publish(payload())
            try! await Task.sleep(nanoseconds: 50_000_000)          // parked mid-delivery of feed 1
            async let unsub: Void = bus.unsubscribe(tok)
            try! await Task.sleep(nanoseconds: 50_000_000)
            let appsBeforeOpen = log.values.count
            await gate.open()
            try! await unsub                                         // barrier: returns only after in-flight apply
            check("unsubscribe barrier: in-flight completed exactly once", log.values.count == 1 && appsBeforeOpen <= 1)
            try! await Task.sleep(nanoseconds: 100_000_000)
            check("unsubscribe barrier: zero applications after return", log.values.count == 1)
        }
        // ===== finding 5: param sequencer - ordering race + future rev + seek barrier =====
        do {
            final class ApplyLog: @unchecked Sendable { private let l = NSLock(); private var revs: [UInt64] = []
                func add(_ r: UInt64) { l.lock(); revs.append(r); l.unlock() }
                var values: [UInt64] { l.lock(); defer { l.unlock() }; return revs } }
            struct SeqSink: PhotonSharpParamSink { let log: ApplyLog
                func applySharpParams(_ p: PhotonSharpParams, fence f: PhotonFence) async -> PhotonParamApplicationResult {
                    log.add(f.revision); return .applied(fence: f) } }
            let log = ApplyLog()
            let seq = PhotonParamSequencer(session: 1, sink: SeqSink(log: log))
            let s1 = await seq.submit(PhotonSharpParams(), fence: f())
            let s2 = await seq.submit(PhotonSharpParams(), fence: f(1, 0, 1))
            let s3 = await seq.submit(PhotonSharpParams(), fence: f(1, 0, 2))
            check("sequencer: all applied with identity fences 1,2,3", [s1, s2, s3] == [.applied(fence: f(1,0,1)), .applied(fence: f(1,0,2)), .applied(fence: f(1,0,3))])
            check("sequencer: sink saw strictly ordered applies", log.values == [1, 2, 3])
            // race: two concurrent submits of the SAME current fence -> exactly one applied, one stale
            async let c1 = seq.submit(PhotonSharpParams(), fence: f(1, 0, 3))
            async let c2 = seq.submit(PhotonSharpParams(), fence: f(1, 0, 3))
            let cr = await [c1, c2]
            let appliedN = cr.filter { if case .applied = $0 { return true }; return false }.count
            let staleN = cr.filter { if case .stale = $0 { return true }; return false }.count
            check("sequencer race: exactly one same-fence submit applied", appliedN == 1 && staleN == 1)
            // future revision: rejected, never rewritten
            let future = await seq.submit(PhotonSharpParams(), fence: f(1, 0, 100))
            if case .stale(.unissuedRevision) = future { check("sequencer: future rev rejected unissued", true) } else { check("sequencer: future rev rejected unissued", false) }
            // seek barrier: submit parked? queue a submit then seek; submit must resolve .stale
            let seq2 = PhotonParamSequencer(session: 1, sink: SeqSink(log: log))
            let slow = Gate()
            struct SlowSeqSink: PhotonSharpParamSink { let gate: Gate
                func applySharpParams(_ p: PhotonSharpParams, fence f: PhotonFence) async -> PhotonParamApplicationResult {
                    await gate.wait(); return .applied(fence: f) } }
            let seq3 = PhotonParamSequencer(session: 1, sink: SlowSeqSink(gate: slow))
            async let a1 = seq3.submit(PhotonSharpParams(), fence: f())       // goes in-flight, parks
            try! await Task.sleep(nanoseconds: 50_000_000)
            async let a2 = seq3.submit(PhotonSharpParams(), fence: f())       // queued behind it
            try! await Task.sleep(nanoseconds: 50_000_000)
            async let barrier: Void = seq3.advanceSegment()                   // cancels queued, awaits in-flight quiescence
            try! await Task.sleep(nanoseconds: 50_000_000)
            await slow.open()                                                 // let the in-flight apply drain
            try! await barrier                                                 // barrier returns only after drain
            let r_a1 = await a1
            let r_a2 = await a2
            if case .applied(let af) = r_a1 { check("seek barrier: in-flight applied with identity fence", af.segment == 0 && af.revision == 1) } else { check("seek barrier: in-flight applied with identity fence", false) }
            let a2IsStale: Bool
            if case .stale = r_a2 { a2IsStale = true } else { a2IsStale = false }
            check("seek barrier: second same-fence submit stale", a2IsStale)
            let post = await seq3.submit(PhotonSharpParams(), fence: f(1, 1, 0))
            if case .applied(let pf) = post { check("seek barrier: post-seek apply on new segment", pf.segment == 1 && pf.revision == 1) } else { check("seek barrier: post-seek apply on new segment", false) }
        }
        // ===== finding 6: rotated/cropped/partial/presenter-validated geometry =====
        do {
            check("rotation r90 uses horizontal*SAR for ratio", {
                let g = geo(.r90, w: 128, h: 64, ow: 512, oh: 512, sar: 2.0)!
                return abs((g.outputSourceRatio ?? -1) - 2.0) < 1e-9 }())   // visible height = 128*2=256, 512/256=2
            check("crop out of bounds rejected", geo(crop: PhotonCropRect(x: 60, y: 0, width: 10, height: 10)) == nil)
            check("partial output dims rejected", geo(ow: 128, oh: nil) == nil)
            check("presenter ahead of fence rejected", geo(prev: 5, fence: f(1, 0, 2)) == nil)
            check("valid crop accepted", geo(crop: PhotonCropRect(x: 0, y: 0, width: 32, height: 18)) != nil)
            // cache hard reset on seek
            var cache = PhotonGeometryCache(session: 1)
            _ = cache.update(geo(fence: f(1, 0, 1)), fence: f(1, 0, 1))
            check("cache holds same-segment geometry", cache.lastGood != nil)
            let after = cache.update(nil, fence: f(1, 1, 1))
            check("cache hard-resets on seek", after == nil && cache.lastGood == nil)
        }
        // ===== finding 7: noise/feed invalid states, typed =====
        do {
            func feedNoised(_ n: PhotonNoiseEstimate, smooth: Double = 0.3, fps: Double = 25, isCut: Bool = false, cut: PhotonCutInfo? = nil) -> PhotonSceneFeed? {
                PhotonSceneFeed(fence: f(), sequence: 1, peak: 0.5, contrast: 0.3, noise: n, smoothPeak: 0.5,
                                smoothContrast: 0.3, smoothNoise: smooth, fps: fps, color: .unknown,
                                isCut: isCut, baselinePbs: nil, baselineContrast: nil, cut: cut)
            }
            check("classFlag 5 invalid", feedNoised(.classFlag(5)) == nil)
            check("classFlag NaN invalid", feedNoised(.classFlag(.nan)) == nil)
            check("measured empty estimator invalid", feedNoised(.measured(0.5, estimator: "")) == nil)
            check("measured 1.5 invalid", feedNoised(.measured(1.5, estimator: "p2-v1")) == nil)
            check("measured valid accepted", feedNoised(.measured(0.2, estimator: "p2-v1")) != nil)
            check("class flag 0.3 accepted", feedNoised(.classFlag(0.3)) != nil)
            check("smoothNoise 2 invalid", feedNoised(.classFlag(0.3), smooth: 2) == nil)
            check("fps 0 invalid", feedNoised(.classFlag(0.3), fps: 0) == nil)
            let cut = PhotonCutInfo(sequence: 1, firedPtsSeconds: 1, state: .estimated(ptsSeconds: 0.9))
            check("isCut without block invalid", feedNoised(.classFlag(0.3), isCut: true, cut: nil) == nil)
            check("block without isCut invalid", feedNoised(.classFlag(0.3), isCut: false, cut: cut) == nil)
            check("consistent cut accepted", feedNoised(.classFlag(0.3), isCut: true, cut: cut) != nil)
        }
        // ===== finding 7 evidence: ACTUAL v3.1 producer wire codec (recorded bytes) =====
        do {
            // actual recorded wire from /tmp/mpv/v50f4.log sha256 ed7a67d18f495286fd612c73cadf0f658ee6569df453ada92a6cefb0c6fb78da (2.897s; 9 recorded lines total, ALL non-cut)
            let line1 = "peak=0.2308;contrast=0.4370;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=0.0167;motion=0.0000;smooth_peak=0.2404;smooth_contrast=0.4320;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1250;warmth=-0.0039"
            let r1 = try! PhotonProducerWireV31.parse(line1)
            check("real wire: fields parsed exact", r1.peak == 0.2308 && r1.noise == 0.1 && r1.motion == 0 && r1.smoothPeak == 0.2404 && r1.fps == 23.98 && r1.isHDR == false && r1.hasFeed == true)
            check("real wire: optional fields", r1.baselinePbs == 16.7768 && r1.baselineContrast == 0.2314 && r1.hueNormalized == 0.125 && r1.warmth == -0.0039)
            check("real wire: no cut block", r1.cutSeq == nil && r1.cutState == nil && r1.postCutPbs == nil)
            check("real wire: byte-exact roundtrip", PhotonProducerWireV31.encode(r1)! == line1)
            // ALL 9 recorded lines from v50f4.log (byte-exact roundtrip each; ALL non-cut -
            // no recorded cut line exists in the harness logs, grep-verified)
            let recordedLines = [line1,
                "peak=0.2357;contrast=0.4505;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=0.0167;motion=0.0856;smooth_peak=0.2395;smooth_contrast=0.4350;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1250;warmth=-0.0039",
                "peak=0.2339;contrast=0.4417;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=0.0167;motion=0.0241;smooth_peak=0.2388;smooth_contrast=0.4358;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1250;warmth=-0.0039",
                "peak=0.2217;contrast=0.3963;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0167;motion=0.1987;smooth_peak=0.2354;smooth_contrast=0.4280;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1250;warmth=-0.0039",
                "peak=0.1725;contrast=0.2253;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0165;motion=0.9888;smooth_peak=0.1782;smooth_contrast=0.2437;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1293;warmth=-0.0038",
                "peak=0.1615;contrast=0.2070;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0165;motion=0.8353;smooth_peak=0.1743;smooth_contrast=0.2351;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1281;warmth=-0.0039",
                "peak=0.1542;contrast=0.1948;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0166;motion=0.6714;smooth_peak=0.1713;smooth_contrast=0.2290;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1272;warmth=-0.0039",
                "peak=0.1432;contrast=0.1765;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0166;motion=0.6291;smooth_peak=0.1651;smooth_contrast=0.2175;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1259;warmth=-0.0039",
                "peak=0.1431;contrast=0.1765;noise=0.1000;block=0.0000;ring=2.5889;rlevel=0.0000;sat=0.0167;motion=0.4109;smooth_peak=0.1619;smooth_contrast=0.2116;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1252;warmth=-0.0039"]
            check("exactly 9 recorded lines in fixture", recordedLines.count == 9)
            check("ALL 9 recorded lines byte-exact roundtrip", recordedLines.allSatisfy { (try? PhotonProducerWireV31.parse($0)).flatMap { PhotonProducerWireV31.encode($0) } == $0 })
            // sat unavailable sentinel maps to nil and back
            let satNil = line1.replacingOccurrences(of: "sat=0.0167", with: "sat=-1.0000")
            let rs = try! PhotonProducerWireV31.parse(satNil)
            check("sat -1.0 sentinel -> nil -> re-encoded", rs.sat == nil && PhotonProducerWireV31.encode(rs)! == satNil)
            // SYNTHESIZED minimal fixture (producer omits nil keys structurally) - labeled synthetic, not recorded
            let minimal = "peak=0.2308;contrast=0.4370;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=-1.0000;motion=0.0000;smooth_peak=0.2404;smooth_contrast=0.4320;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true"
            let rm = try! PhotonProducerWireV31.parse(minimal)
            check("absent optional keys parse nil + roundtrip", rm.baselinePbs == nil && rm.hueNormalized == nil && rm.warmth == nil && PhotonProducerWireV31.encode(rm)! == minimal)
            // invalid fixtures, typed
            do { _ = try PhotonProducerWireV31.parse(line1 + ";peak=0.5"); check("duplicate key throws", false) }
            catch PhotonProducerWireV31.WireError.duplicateKey(let k) { check("duplicate key throws", k == "peak") } catch { check("duplicate key throws", false) }
            do { _ = try PhotonProducerWireV31.parse(line1 + ";evil=2"); check("unknown key throws", false) }
            catch PhotonProducerWireV31.WireError.unknownKey(let k) { check("unknown key throws", k == "evil") } catch { check("unknown key throws", false) }
            do { _ = try PhotonProducerWireV31.parse(line1.replacingOccurrences(of: "is_hdr=false", with: "is_hdr=1")); check("bad bool throws", false) }
            catch PhotonProducerWireV31.WireError.badBool(let k, _) { check("bad bool throws", k == "is_hdr") } catch { check("bad bool throws", false) }
            do { _ = try PhotonProducerWireV31.parse(line1 + ";cut_seq=3"); check("cut fields with is_cut=false throws", false) }
            catch PhotonProducerWireV31.WireError.cutContradiction { check("cut fields with is_cut=false throws", true) } catch { check("cut fields with is_cut=false throws", false) }
            let estimatedOnly = line1.replacingOccurrences(of: "is_cut=false", with: "is_cut=true") + ";cut_seq=3;cut_pts=1.234567;fire_pts=1.234690;cut_state=estimated"
            let re = try! PhotonProducerWireV31.parse(estimatedOnly)
            check("estimated cut identity accepted, no pbs", re.cutState == .estimated && re.postCutPbs == nil && re.cutSeq == 3)
            do { _ = try PhotonProducerWireV31.parse(estimatedOnly + ";post_cut_pbs=42.0000"); check("post_cut_pbs before confirmed throws", false) }
            catch PhotonProducerWireV31.WireError.cutContradiction { check("post_cut_pbs before confirmed throws", true) } catch { check("post_cut_pbs before confirmed throws", false) }
            let confirmed = estimatedOnly.replacingOccurrences(of: "cut_state=estimated", with: "cut_state=confirmed") + ";post_cut_pbs=42.0000"
            check("confirmed cut roundtrip", PhotonProducerWireV31.encode(try! PhotonProducerWireV31.parse(confirmed))! == confirmed)
            do { _ = try PhotonProducerWireV31.parse(line1 + ";cut_seq=-2"); check("negative cut_seq throws", false) }
            catch PhotonProducerWireV31.WireError.badNumber(let k, _) { check("negative cut_seq throws", k == "cut_seq") }
            catch { check("negative cut_seq throws", false) }
        }
        // ===== guard self-release trap: executable-tested via subprocess (bounded) =====
        do {
            // l9trap (trap_main.swift, built by run-manual.sh alongside this binary) calls
            // release() from INSIDE byteProvider. Expected: uncaught signal (SIGILL) with the
            // unsupported-reentry message on stderr, within 5s - never a deadlock, never silent.
            let dir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
            let trapURL = dir.appendingPathComponent("l9trap")
            let proc = Process()
            proc.executableURL = trapURL
            var env = ProcessInfo.processInfo.environment
            env["LD_LIBRARY_PATH"] = dir.path
            proc.environment = env
            let errPipe = Pipe(); let outPipe = Pipe()
            proc.standardError = errPipe; proc.standardOutput = outPipe
            var timedOut = false
            do {
                try proc.run()
                let deadline = Date().addingTimeInterval(5)
                while proc.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.02) }
                if proc.isRunning { proc.terminate(); timedOut = true }
                proc.waitUntilExit()
                let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                let out = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                check("trap subprocess: bounded, uncaught signal, message, no silent pass",
                      !timedOut && proc.terminationReason == .uncaughtSignal &&
                      err.contains("unsupported reentry") && !out.contains("TRAP-NOT-FIRED"))
            } catch {
                check("trap subprocess: bounded, uncaught signal, message, no silent pass", false)
            }
        }
        // ===== r4 review: algo domain, safenum parity, strict canonical parse, semantic adapter =====
        do {
            let line1 = "peak=0.2308;contrast=0.4370;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=0.0167;motion=0.0000;smooth_peak=0.2404;smooth_contrast=0.4320;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true;baseline_pbs=16.7768;baseline_contrast=0.2314;hue=0.1250;warmth=-0.0039"
            let satNil = line1.replacingOccurrences(of: "sat=0.0167", with: "sat=-1.0000")
            // algo pinned 0...4 (set-algo :1364-1366, cycle %5 :1398-1399, names :44)
            check("algo 4 valid in params", { var p = PhotonSharpParams(); p.algo = 4; return !p.violations().contains(where: { if case .invalidAlgo = $0 { return true }; return false }) }())
            check("algo 5 rejected in params", { var p = PhotonSharpParams(); p.algo = 5; return p.violations().contains(.invalidAlgo(5)) }())
            check("setAlgo(4) command passes prevalidation", PhotonSharpCommand.setAlgo(4).prevalidationFailure() == nil)
            check("setAlgo(5) command rejected typed", PhotonSharpCommand.setAlgo(5).prevalidationFailure() == .outOfRange(field: "algo"))
            check("cycleAlgo needs no value", PhotonSharpCommand.cycleAlgo.prevalidationFailure() == nil)
            // safenum parity: Record init rejects NaN/Inf/>1e12, accepts exactly 1e12
            func mkRec(_ peak: Double) -> PhotonProducerWireV31.Record? {
                PhotonProducerWireV31.Record(peak: peak, contrast: 0.4, noise: 0.1, block: 0, ring: 0, rlevel: 0,
                    sat: nil, motion: 0, smoothPeak: 0.2, smoothContrast: 0.4, smoothNoise: 0.1, fps: 23.98,
                    isHDR: false, isCut: false, hasFeed: true, baselinePbs: nil, baselineContrast: nil,
                    hueNormalized: nil, warmth: nil, cutSeq: nil, cutPtsSeconds: nil, firePtsSeconds: nil,
                    cutState: nil, postCutPbs: nil)
            }
            check("Record rejects NaN", mkRec(.nan) == nil)
            check("Record rejects +Inf", mkRec(.infinity) == nil)
            check("Record rejects >1e12", mkRec(1.2e12) == nil)
            check("Record accepts exactly 1e12 boundary", mkRec(1e12) != nil)
            check("Record init enforces cut consistency", PhotonProducerWireV31.Record(peak: 0.2, contrast: 0.4, noise: 0.1, block: 0, ring: 0, rlevel: 0, sat: nil, motion: 0, smoothPeak: 0.2, smoothContrast: 0.4, smoothNoise: 0.1, fps: 24, isHDR: false, isCut: true, hasFeed: true, baselinePbs: nil, baselineContrast: nil, hueNormalized: nil, warmth: nil, cutSeq: 1, cutPtsSeconds: 1.0, firePtsSeconds: 1.1, cutState: .estimated, postCutPbs: 42) == nil)
            // encode re-validates mutable fields: mutation to NaN makes encode nil (no impossible payload)
            var mutated = mkRec(0.2)!
            mutated.peak = .nan
            check("encode of invalid mutated Record returns nil", PhotonProducerWireV31.encode(mutated) == nil)
            // locale/rounding/-0: '.' decimal only, %.4f rounding, -0.0 preserved
            check("1/3 rounds %.4f", PhotonProducerWireV31.encode(mkRec(1.0/3.0)!)!.contains("peak=0.3333"))
            let negZero = PhotonProducerWireV31.encode(mkRec(-0.0)!)!
            check("-0.0 encodes -0.0000", negZero.contains("peak=-0.0000"))
            let parsedNegZero = try! PhotonProducerWireV31.parse(negZero)
            check("-0.0 parse preserves sign", parsedNegZero.peak == -0.0 && parsedNegZero.peak.sign == .minus)
            do { _ = try PhotonProducerWireV31.parse("peak=0,2308;contrast=0.4370;noise=0.1000;block=0.0000;ring=0.0000;rlevel=0.0000;sat=-1.0000;motion=0.0000;smooth_peak=0.2404;smooth_contrast=0.4320;smooth_noise=0.1000;fps=23.9800;is_hdr=false;is_cut=false;has_feed=true"); check("comma decimal rejected", false) }
            catch PhotonProducerWireV31.WireError.badNumber(let k, _) { check("comma decimal rejected", k == "peak") } catch { check("comma decimal rejected", false) }
            // strict canonical separators
            do { _ = try PhotonProducerWireV31.parse(line1 + ";"); check("trailing separator rejected", false) }
            catch PhotonProducerWireV31.WireError.malformedPair { check("trailing separator rejected", true) } catch { check("trailing separator rejected", false) }
            do { _ = try PhotonProducerWireV31.parse(line1.replacingOccurrences(of: ";contrast=", with: ";;contrast=")); check("empty segment rejected", false) }
            catch PhotonProducerWireV31.WireError.malformedPair { check("empty segment rejected", true) } catch { check("empty segment rejected", false) }
            // cut timeline (SYNTHESIZED, producer-pinned :5719-5748; no recorded cut line exists in harness logs)
            let estLine = line1.replacingOccurrences(of: "is_cut=false", with: "is_cut=true") + ";cut_seq=7;cut_pts=12.345678;fire_pts=12.345790;cut_state=estimated"
            let confLine = line1.replacingOccurrences(of: "is_cut=false", with: "is_cut=true") + ";cut_seq=7;cut_pts=12.345678;fire_pts=12.412300;cut_state=confirmed;post_cut_pbs=51.2500"
            let estR = try! PhotonProducerWireV31.parse(estLine)
            let confR = try! PhotonProducerWireV31.parse(confLine)
            let clearR = try! PhotonProducerWireV31.parse(line1)
            check("timeline estimated: identity only", estR.cutState == .estimated && estR.postCutPbs == nil && estR.cutSeq == 7)
            check("timeline confirmed: same seq adds post pbs", confR.cutState == .confirmed && confR.postCutPbs == 51.25 && confR.cutSeq == estR.cutSeq)
            check("timeline cleared: no cut fields", clearR.isCut == false && clearR.cutSeq == nil)
            check("timeline roundtrips byte-exact", PhotonProducerWireV31.encode(estR)! == estLine && PhotonProducerWireV31.encode(confR)! == confLine)
            // semantic adapter: explicit unknown, never inferred
            let hdrRec = try! PhotonProducerWireV31.parse(line1.replacingOccurrences(of: "is_hdr=false", with: "is_hdr=true"))
            let sem = PhotonSceneFeedSemantics.from(hdrRec)
            check("semantics: is_hdr is NOT color metadata (always unknown)", sem.color == .unknown)
            check("semantics: sat sentinel is unknown not 0", sem.saturation == nil || sem.saturation != 0)
            check("semantics: noise is class flag", sem.noise == .classFlag(0.1))
            let semSat = PhotonSceneFeedSemantics.from(try! PhotonProducerWireV31.parse(satNil))
            check("semantics: -1.0 sentinel maps to nil", semSat.saturation == nil)
            // halo -> temporalAlpha derived pin (:1383-1386)
            check("halo-derived temporalAlpha exact", abs(PhotonSharpCommand.haloDerivedTemporalAlpha(0.65) - 0.65 * (1.0 - 0.12 * 0.65)) < 1e-6)
            check("halo-derived clamps input like handler", abs(PhotonSharpCommand.haloDerivedTemporalAlpha(2.0) - 0.65 * 0.88) < 1e-6 && abs(PhotonSharpCommand.haloDerivedTemporalAlpha(-1.0) - 0.65) < 1e-6)
        }
        // ===== finding 4c: global bounds - subscriber limit + global queue cap =====
        do {
            let bus = PhotonBoundedFeedBus(session: 1)
            let gate = Gate(); let log = FenceLog()
            var tokens: [PhotonSubscriptionToken] = []
            for _ in 0..<PhotonBoundedFeedBus.maxSubscribers {
                tokens.append(try! await bus.subscribe(ParkSink(gate: gate, log: log), policy: PhotonFeedPolicy(capacity: 1, overflow: .latestWins)!))
            }
            do { _ = try await bus.subscribe(LogSink(log: log), policy: PhotonFeedPolicy(capacity: 1, overflow: .latestWins)!)
                check("subscriber limit throws", false) }
            catch PhotonBusError.subscriberLimit(let m) { check("subscriber limit throws", m == PhotonBoundedFeedBus.maxSubscribers) } catch { check("subscriber limit throws", false) }
            // global queue cap: 32 parked subscribers x capacity 64 -> 2048 potential > 1024 cap
            let bus2 = PhotonBoundedFeedBus(session: 1)
            let gate2 = Gate(); let log2 = FenceLog()
            for _ in 0..<17 { _ = try! await bus2.subscribe(ParkSink(gate: gate2, log: log2), policy: PhotonFeedPolicy(capacity: 64, overflow: .latestWins)!) }
            for _ in 0..<1100 { _ = try! await bus2.publish(payload()) }
            try! await Task.sleep(nanoseconds: 100_000_000)
            let st2 = await bus2.stats
            check("global queue cap enforced (droppedGlobalCap > 0)", st2.droppedGlobalCap > 0)
            await gate.open(); await gate2.open()
        }
        // ===== finding 5b: reentrant publish with EXACT identities =====
        do {
            struct Reentrant: PhotonSceneFeedSink { let bus: PhotonBoundedFeedBus; let log: FenceLog
                func onSceneFeed(_ feed: PhotonSceneFeed) async {
                    log.add(feed.fence)
                    if feed.sequence == 1 { _ = try? await bus.publish(payload(peak: 0.9)) } } }
            let bus = PhotonBoundedFeedBus(session: 1)
            let log = FenceLog()
            _ = try! await bus.subscribe(Reentrant(bus: bus, log: log), policy: PhotonFeedPolicy(capacity: 4, overflow: .latestWins)!)
            let published = try! await bus.publish(payload())
            try! await Task.sleep(nanoseconds: 200_000_000)
            check("reentrant: exact identities [1,2]", log.values.count == 2 && log.values[0] == (0, published.fence.revision) && log.values[1] == (0, published.fence.revision + 1))
            let st = await bus.stats
            check("reentrant: exactly 2 published 2 delivered", st.published == 2 && st.delivered == 2)
        }
        // ===== finding 4d: shutdown rejects new work AND barriers in-flight =====
        do {
            let bus = PhotonBoundedFeedBus(session: 1)
            let gate = Gate(); let log = FenceLog()
            _ = try! await bus.subscribe(ParkSink(gate: gate, log: log), policy: PhotonFeedPolicy(capacity: 4, overflow: .latestWins)!)
            _ = try! await bus.publish(payload())
            try! await Task.sleep(nanoseconds: 50_000_000)       // parked mid-delivery
            async let sd: Void = try bus.shutdown()
            try! await Task.sleep(nanoseconds: 50_000_000)
            await gate.open()
            do { try await sd } catch { check("shutdown barrier completed", false) }  // returns only after in-flight apply
            check("shutdown barrier: in-flight completed exactly once", log.values.count == 1)
            do { _ = try await bus.publish(payload()); check("publish after shutdown throws", false) }
            catch PhotonBusError.shutdown { check("publish after shutdown throws", true) } catch { check("publish after shutdown throws", false) }
            do { _ = try await bus.subscribe(LogSink(log: log), policy: PhotonFeedPolicy(capacity: 1, overflow: .dropNewest)!); check("subscribe after shutdown throws", false) }
            catch PhotonBusError.shutdown { check("subscribe after shutdown throws", true) } catch { check("subscribe after shutdown throws", false) }
        }
        // ===== r3-r5 bounded fixes (Main directive: independent bugs do NOT wait for L1 binding) =====
        do {
            // (a) layout (w+1)/2 overflow: Int.max must not trap before checked multiplication
            _ = try? PhotonPixelFormatKind.yuv420p8.planeLayouts(width: Int.max, height: 1)   // survival = no trap
            check("layout Int.max width no overflow trap", true)
            do { _ = try PhotonPixelFormatKind.rgba8.planeLayouts(width: Int.max, height: 1); check("rgba Int.max throws checked", false) }
            catch PhotonSnapshotError.extentOverflow { check("rgba Int.max throws checked", true) } catch { check("rgba Int.max throws checked", false) }
            // (b) snapshot public init preflight: 1-byte planes for 64x36 rejected
            let tiny = try! PhotonPlaneData(rowBytes: 1, rows: 1, bytes: Data(count: 1))
            do { _ = try PhotonPixelSnapshot(observation: .testFixture(), fence: f(), ptsSeconds: 0, planes: [tiny], color: .unknown); check("public init rejects 1-plane", false) }
            catch PhotonSnapshotError.planeCountMismatch { check("public init rejects 1-plane", true) } catch { check("public init rejects 1-plane", false) }
            let wrongRows = [try! PhotonPlaneData(rowBytes: 64, rows: 1, bytes: Data(count: 64)),
                             try! PhotonPlaneData(rowBytes: 32, rows: 18, bytes: Data(count: 576)),
                             try! PhotonPlaneData(rowBytes: 32, rows: 18, bytes: Data(count: 576))]
            do { _ = try PhotonPixelSnapshot(observation: .testFixture(), fence: f(), ptsSeconds: 0, planes: wrongRows, color: .unknown); check("public init layout mismatch throws", false) }
            catch PhotonSnapshotError.metadataMismatch(let p, let fld) { check("public init layout mismatch throws", p == 0 && fld == "rows") } catch { check("public init layout mismatch throws", false) }
            let good = [try! PhotonPlaneData(rowBytes: 64, rows: 36, bytes: Data(count: 2304)),
                        try! PhotonPlaneData(rowBytes: 32, rows: 18, bytes: Data(count: 576)),
                        try! PhotonPlaneData(rowBytes: 32, rows: 18, bytes: Data(count: 576))]
            check("public init exact layouts pass", (try? PhotonPixelSnapshot(observation: .testFixture(), fence: f(), ptsSeconds: 0, planes: good, color: .unknown)) != nil)
            // (c) guard init consistency preflight
            do { _ = try PhotonLeaseGuard(observation: .testFixture(), geometry: geo(fence: f(1, 0, 1))!, fence: f()) { _, m in Data(count: m) }; check("guard init fence mismatch throws", false) }
            catch PhotonLeaseError.inconsistentInit(let fld) { check("guard init fence mismatch throws", fld == "fence") } catch { check("guard init fence mismatch throws", false) }
            do { _ = try PhotonLeaseGuard(observation: .testFixture(), geometry: geo(w: 128)!, fence: f()) { _, m in Data(count: m) }; check("guard init dims mismatch throws", false) }
            catch PhotonLeaseError.inconsistentInit(let fld) { check("guard init dims mismatch throws", fld == "sourceWidth") } catch { check("guard init dims mismatch throws", false) }
            do { _ = try PhotonLeaseGuard(observation: .testFixture(), geometry: geo(pf: "monow")!, fence: f()) { _, m in Data(count: m) }; check("guard init format mismatch throws", false) }
            catch PhotonLeaseError.inconsistentInit(let fld) { check("guard init format mismatch throws", fld == "pixelFormat") } catch { check("guard init format mismatch throws", false) }
            // (d) PTS checked BEFORE provider work
            let ptsProviderRan = Counter()
            let ptsGuard = try! PhotonLeaseGuard(observation: .testFixture(), geometry: geo()!, fence: f()) { _, m in ptsProviderRan.add(); return Data(count: m) }
            do { _ = try ptsGuard.snapshot(ptsSeconds: .nan, color: .unknown); check("non-finite PTS throws before provider", false) }
            catch PhotonSnapshotError.nonFinitePTS { check("non-finite PTS throws before provider", ptsProviderRan.count == 0) } catch { check("non-finite PTS throws before provider", false) }
            // (e) provider reentry marker: inside provider it is set (trap on close), outside it is clear
            var guardBox: PhotonLeaseGuard? = nil
            var insideMarker = false
            guardBox = try! PhotonLeaseGuard(observation: .testFixture(), geometry: geo()!, fence: f()) { _, m in
                insideMarker = PhotonLeaseGuard.isInProviderCallback
                return Data(count: m)
            }
            _ = try! guardBox!.snapshot(ptsSeconds: 0, color: .unknown)
            check("provider reentry marker set inside, clear outside", insideMarker && !PhotonLeaseGuard.isInProviderCallback)
            // (f) reset revival closed
            var t = PhotonFenceTracker(session: 7)
            do { try t.resetSession(7); check("resetSession same id throws", false) }
            catch PhotonFenceOverflow.sessionReuse(let cur) { check("resetSession same id throws", cur == 7) } catch { check("resetSession same id throws", false) }
            try! t.resetSession(8)
            check("resetSession new id ok", t.current == f(8, 0, 0))
            try! t.reset()
            check("reset mints fresh segment (no revival)", t.current == f(8, 1, 0))
            if case .failure(.staleSegment) = t.validateIssued(f(8, 0, 0)) { check("pre-reset fence stale after reset", true) } else { check("pre-reset fence stale after reset", false) }
            // (g) SAR huge-finite product rejected at construction
            check("SAR huge-finite inf product rejected", geo(.r90, w: Int.max / 4, h: 64, sar: 1e300) == nil)
            check("SAR finite product still accepted", geo(.r90, w: 128, h: 64, ow: 512, oh: 512, sar: 2.0) != nil)
        }
        // ===== r3-3 bus: reentrant unsubscribe/shutdown (split cancel, no self-join) + join waiter bound =====
        do {
            final class SelfUnsubSink: PhotonSceneFeedSink {
                let bus: PhotonBoundedFeedBus; let log: FenceLog; let result: LockedBox<String>
                var token: PhotonSubscriptionToken?
                init(bus: PhotonBoundedFeedBus, log: FenceLog, result: LockedBox<String>) { self.bus = bus; self.log = log; self.result = result }
                func onSceneFeed(_ feed: PhotonSceneFeed) async {
                    log.add(feed.fence)
                    guard let tok = token else { result.set("no-token"); return }
                    do { try await bus.unsubscribe(tok); result.set("returned") }
                    catch { result.set("threw \(error)") }
                }
            }
            let bus = PhotonBoundedFeedBus(session: 1)
            let log = FenceLog(); let res = LockedBox<String>()
            let sink = SelfUnsubSink(bus: bus, log: log, result: res)
            let tok = try! await bus.subscribe(sink, policy: PhotonFeedPolicy(capacity: 4, overflow: .latestWins)!)
            sink.token = tok
            _ = try! await bus.publish(payload())
            try! await Task.sleep(nanoseconds: 300_000_000)
            check("reentrant unsubscribe returns (no self-join deadlock)", res.get() == "returned")
            check("reentrant unsubscribe: exactly 1 application", log.values.count == 1)
            _ = try! await bus.publish(payload())
            try! await Task.sleep(nanoseconds: 200_000_000)
            check("reentrant unsubscribe: subscription dropped, no further applications", log.values.count == 1)
            // reentrant shutdown from inside a sink apply
            final class SelfShutdownSink: PhotonSceneFeedSink {
                let bus: PhotonBoundedFeedBus; let result: LockedBox<String>
                init(bus: PhotonBoundedFeedBus, result: LockedBox<String>) { self.bus = bus; self.result = result }
                func onSceneFeed(_ feed: PhotonSceneFeed) async {
                    do { try await bus.shutdown(); result.set("returned") }
                    catch { result.set("threw \(error)") }
                }
            }
            let bus2 = PhotonBoundedFeedBus(session: 1)
            let res2 = LockedBox<String>()
            _ = try! await bus2.subscribe(SelfShutdownSink(bus: bus2, result: res2), policy: PhotonFeedPolicy(capacity: 4, overflow: .latestWins)!)
            _ = try! await bus2.publish(payload())
            try! await Task.sleep(nanoseconds: 300_000_000)
            check("reentrant shutdown returns (no self-join deadlock)", res2.get() == "returned")
            do { _ = try await bus2.publish(payload()); check("publish after reentrant shutdown throws", false) }
            catch PhotonBusError.shutdown { check("publish after reentrant shutdown throws", true) } catch { check("publish after reentrant shutdown throws", false) }
            // join waiter bound: parked pump, 8 joins accepted, 9th throws typed
            let bus3 = PhotonBoundedFeedBus(session: 1)
            let gate = Gate(); let log3 = FenceLog()
            let tok3 = try! await bus3.subscribe(ParkSink(gate: gate, log: log3), policy: PhotonFeedPolicy(capacity: 4, overflow: .latestWins)!)
            _ = try! await bus3.publish(payload())
            try! await Task.sleep(nanoseconds: 100_000_000)   // pump parked mid-apply
            async let j1: Void = try bus3.unsubscribe(tok3)
            async let j2: Void = try bus3.unsubscribe(tok3)
            async let j3: Void = try bus3.unsubscribe(tok3)
            async let j4: Void = try bus3.unsubscribe(tok3)
            async let j5: Void = try bus3.unsubscribe(tok3)
            async let j6: Void = try bus3.unsubscribe(tok3)
            async let j7: Void = try bus3.unsubscribe(tok3)
            async let j8: Void = try bus3.unsubscribe(tok3)
            try! await Task.sleep(nanoseconds: 100_000_000)
            do { try await bus3.unsubscribe(tok3); check("9th join waiter throws typed", false) }
            catch PhotonBusError.joinWaiterLimit(let max) { check("9th join waiter throws typed", max == 8) } catch { check("9th join waiter throws typed", false) }
            await gate.open()
            let _ = try! await (j1, j2, j3, j4, j5, j6, j7, j8)
            check("8 bounded joins completed after gate open", log3.values.count == 1)
        }
        // ===== display typed rejects (MockDisplay - NOT a real backend, labeled) =====
        do {
            struct MockDisplay: PhotonDisplayControl {
                let capabilities: PhotonDisplayCapabilities
                func setDisplayGammaOffset(_ o: Int, fence f: PhotonFence) async -> PhotonDisplayResult {
                    guard f.session == 1 else { return .rejected(.stale(.staleSession(current: 1))) }
                    guard let r = capabilities.gammaOffsetRange else { return .rejected(.unsupported) }
                    return r.contains(o) ? .applied : .rejected(.outOfRange(requested: o, allowed: "\(r)")) }
                func setTargetPeak(_ n: Int, fence f: PhotonFence) async -> PhotonDisplayResult {
                    guard f.session == 1 else { return .rejected(.stale(.staleSession(current: 1))) }
                    guard let r = capabilities.targetPeakRange else { return .rejected(.unsupported) }
                    return r.contains(n) ? .applied : .rejected(.outOfRange(requested: n, allowed: "\(r)")) }
            }
            let disp = MockDisplay(capabilities: PhotonDisplayCapabilities(gammaOffsetRange: -100...100, targetPeakRange: nil))
            check("mock display: gamma applied", await disp.setDisplayGammaOffset(20, fence: f()) == .applied)
            check("mock display: out of range typed", await disp.setDisplayGammaOffset(500, fence: f()) == .rejected(.outOfRange(requested: 500, allowed: "-100...100")))
            check("mock display: peak unsupported typed", await disp.setTargetPeak(1000, fence: f()) == .rejected(.unsupported))
            check("mock display: stale session typed", await disp.setDisplayGammaOffset(0, fence: f(2, 0, 0)) == .rejected(.stale(.staleSession(current: 1))))
        }
        // ===== command prevalidation =====
        do {
            check("command nonFinite typed", PhotonSharpCommand.setAmount(.nan).prevalidationFailure() != nil)
            check("command algo range typed", PhotonSharpCommand.setAlgo(9).prevalidationFailure() == .outOfRange(field: "algo"))
            check("command temporal range typed", PhotonSharpCommand.setTemporalMode(5).prevalidationFailure() == .outOfRange(field: "temporalMode"))
            check("command valid passes", PhotonSharpCommand.setAmount(1.2).prevalidationFailure() == nil)
        }
        print(failures == 0 ? "ALL_CHECKS_PASS" : "FAILURES=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
// Thread join + locked box helpers
extension Thread { func join() { while !isFinished { Thread.sleep(forTimeInterval: 0.005) } } }
final class LockedBox<T>: @unchecked Sendable { private let l = NSLock(); private var v: T?
    func set(_ x: T?) { l.lock(); v = x; l.unlock() }
    func get() -> T? { l.lock(); defer { l.unlock() }; return v } }
