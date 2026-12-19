import Foundation
import GorAVCore
import GorAVFFmpegAdapter
import GorAVPhotonInterface

final class Flag: @unchecked Sendable { let l = NSLock(); var v = false; func set() { l.lock(); v = true; l.unlock() }; func get() -> Bool { l.lock(); defer { l.unlock() }; return v } }

func mkRecord(sat: Double?) -> PhotonProducerWireV31.Record? {
    PhotonProducerWireV31.Record(peak: 0.2, contrast: 0.4, noise: 0.1, block: 0, ring: 0, rlevel: 0,
        sat: sat, motion: 0, smoothPeak: 0.2, smoothContrast: 0.4, smoothNoise: 0.1, fps: 25,
        isHDR: false, isCut: false, hasFeed: true, baselinePbs: nil, baselineContrast: nil,
        hueNormalized: nil, warmth: nil, cutSeq: nil, cutPtsSeconds: nil, firePtsSeconds: nil,
        cutState: nil, postCutPbs: nil)
}

@main struct L9Probe {
    static func main() async {
        // F3a: non-nil literal -1.0 -> init accepts? encode -> parse roundtrip?
        if let r = mkRecord(sat: -1.0) {
            let enc = PhotonProducerWireV31.encode(r)
            let back = enc.flatMap { try? PhotonProducerWireV31.parse($0) }
            print("F3a initAccepted=true enc=\(enc ?? "nil") roundtripSat=\(back?.sat.map { String($0) } ?? "nil") COLLISION=\(back?.sat == nil)")
        } else { print("F3a initAccepted=false (init rejects literal -1.0)") }
        // F3b: negative non-sentinel -0.5
        if let r = mkRecord(sat: -0.5) {
            let back = PhotonProducerWireV31.encode(r).flatMap { try? PhotonProducerWireV31.parse($0) }
            print("F3b negNonSentinelAccepted=true roundtripSat=\(back?.sat.map { String($0) } ?? "nil")")
        } else { print("F3b negNonSentinelAccepted=false") }
        // F3c: valid 0.0167 exact roundtrip
        if let r = mkRecord(sat: 0.0167) {
            let enc = PhotonProducerWireV31.encode(r)!
            let back = try! PhotonProducerWireV31.parse(enc)
            print("F3c validRoundtrip=\(back.sat == 0.0167) wire=\(enc.components(separatedBy: ";").first { $0.hasPrefix("sat=") } ?? "?")")
        }
        // F3d: nil -> wire -1.0000 -> nil
        if let r = mkRecord(sat: nil) {
            let enc = PhotonProducerWireV31.encode(r)!
            let back = try! PhotonProducerWireV31.parse(enc)
            print("F3d nilRoundtrip=\(back.sat == nil) wireHasMinus1=\(enc.contains("sat=-1.0000"))")
        }

        // F2: Main's original case - provider thread A spawns B; B calls close;
        // A waits for B while A's reader is outstanding. Watchdog 3s.
        let fence = PhotonFence(session: 1, segment: 0, revision: 0)
        guard let geo = PhotonFrameGeometry(fence: fence, presenterRevision: 0, sourceWidth: 64, sourceHeight: 36,
                                            outputWidth: nil, outputHeight: nil, rotation: .r0, crop: nil,
                                            sampleAspectRatio: 1, pointsPerPixel: 1, ptsSeconds: 0,
                                            containerFPS: 25, pixelFormat: "yuv420p", color: .unknown) else { print("geo nil"); exit(2) }
        let obs = FrameObservation.testFixture()
        let copyStarted = Flag(); let bDone = Flag(); let aPastJoin = Flag()
        let guard_ = try! PhotonLeaseGuard(observation: obs, geometry: geo, fence: geo.fence) { plane, maxBytes in
            copyStarted.set()
            // A spawns B which closes the lease, then A waits for B
            let b = Thread {
                LeaseBoxHolder.shared.lease?.release()
                bDone.set()
            }
            b.start()
            while !bDone.get() { usleep(1000) }   // A waits for B (the dependency the guard cannot see)
            aPastJoin.set()
            return Data(repeating: 0, count: maxBytes)
        }
        LeaseBoxHolder.shared.lease = guard_
        let snapThread = Thread { _ = try? guard_.snapshot(ptsSeconds: 0, color: .unknown) }
        snapThread.start()
        var waited = 0
        while !copyStarted.get() && waited < 2000 { usleep(1000); waited += 1 }
        // watchdog: 3s for the cycle to resolve
        var w = 0
        while !aPastJoin.get() && w < 3000 { usleep(1000); w += 1 }
        if aPastJoin.get() {
            print("F2 cross-thread: close+join RESOLVED (no cycle)")
        } else {
            print("F2 cross-thread: DEADLOCK_CYCLE_CONFIRMED (B joins waiting A; A waits B; state=\(guard_.currentState) deferred=\(guard_.hasDeferredJoin))")
        }
        exit(0)
    }
}
final class LeaseBoxHolder: @unchecked Sendable { static let shared = LeaseBoxHolder(); var lease: PhotonLeaseGuard? }
