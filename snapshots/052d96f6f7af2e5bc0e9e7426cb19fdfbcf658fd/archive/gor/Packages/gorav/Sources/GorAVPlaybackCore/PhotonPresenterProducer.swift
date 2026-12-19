import Foundation
import GorAVCore

/// Live sharp/grain parameters, never values inferred from an encode receipt.
public struct PhotonProducerSnapshot: Sendable {
    public let token:UUID
    public let epoch:UInt64
    public let revision:UInt64
    public let sourceWidth:Int,sourceHeight:Int,outputWidth:Int,outputHeight:Int
    public let sharp:[String:Double],grain:[String:Double]
    public let pictureWidth:Double,pictureHeight:Double
    public let hasSceneFeed:Bool
    public let sharpEnabled:Bool,grainEnabled:Bool
    /// The exact sharp/grain TARGET configuration this snapshot was minted under (the producer's
    /// targets, never derived from runtime state).
    public let sharpTarget:Bool,grainTarget:Bool
}

/// The immutable ACTIVATION pin captured at export-request freeze time (before any preparePhoton of
/// that export): the LIVE producer generation (token + renderer epoch) and the sharp/grain TARGET
/// configuration. This is an activation-continuity sub-proof, NOT a full look/parameter pin: it catches
/// a freeze->render producer reset or target-config drift (an epoch change resets the producer and
/// renews the token, so a reset always breaks the pin), and it does NOT catch same-token parameter
/// drift from sceneFeed/clock/raster movement between freeze and render. It is never an as-seen exact
/// look proof and never a Lua seal closure. Carries NO revision - every snapshot() mint advances it, so
/// a revision can never be pinned at freeze time. Live producer state read under the renderer's lock,
/// never completed telemetry. NOT the Lua seal epoch:ordinal and NOT the mpv glsl-shaders chain state;
/// never present it as seal proof.
public struct PhotonFrozenActivationPin: Equatable, Sendable {
    /// The producer token at freeze time (the producer generation; an epoch change resets the producer
    /// and renews the token, so a freeze->render producer reset always breaks the pin).
    public let token: UUID
    /// The renderer epoch the photon activation was bound to at freeze time; equal to the producer's
    /// initialized epoch (the guard refuses a pre-first-snapshot token the render would never use).
    public let epoch: UInt64
    /// The exact sharp TARGET configuration at freeze time (the producer's sharpTarget, never a guess
    /// from runtime state; mirrors PhotonProducerSnapshot.sharpTarget).
    public let sharpTarget: Bool
    /// The exact grain TARGET configuration at freeze time (mirrors PhotonProducerSnapshot.grainTarget).
    public let grainTarget: Bool
    public init(token: UUID, epoch: UInt64, sharpTarget: Bool, grainTarget: Bool) {
        self.token = token
        self.epoch = epoch
        self.sharpTarget = sharpTarget
        self.grainTarget = grainTarget
    }
    /// The fail-closed freeze guard, pure. nil = photon off, the activation epoch stale (the source
    /// changed after activation), or the producer not yet initialized on this epoch (post-reset,
    /// pre-first-snapshot: its unread token is one the render would never use). Never mints a snapshot
    /// to find out. The renderer calls this under its lock with its live state.
    public static func capture(photonEnabled: Bool, activationEpoch: UInt64?, epoch: UInt64,
                               producerEpoch: UInt64?, token: UUID,
                               sharpTarget: Bool, grainTarget: Bool) -> PhotonFrozenActivationPin? {
        guard photonEnabled, let activationEpoch, activationEpoch == epoch,
              let producerEpoch, producerEpoch == epoch else { return nil }
        return PhotonFrozenActivationPin(token: token, epoch: epoch,
                                         sharpTarget: sharpTarget, grainTarget: grainTarget)
    }
}

/// Serial owner used by the renderer under its lock. No render callback drives
/// scene smoothing. Before a real scene feed, Lua's explicit no-feed state is used.
public struct PhotonPresenterProducer: Sendable {
    public enum Failure:Error,Equatable {
        case invalidRaster,staleEpoch,invalidTime
        /// The snapshot-mint counter would wrap: refused, never wrapped to 0 (a wrap could re-match an old reservation).
        case revisionExhausted
        /// The E0 next-mint reservation did not match this producer's state: refused BEFORE any state change or mint.
        case staleReservation(PhotonNextMintStale)
    }
    public let token=UUID()
    private var epoch:UInt64?
    private var sharp=PhotonSharpRuntime(),grain=PhotonGrainRuntime()
    private var sharpPublisher=PhotonParameterPublisher(),grainPublisher=PhotonParameterPublisher()
    private var feedPresent=false
    private var sharpTarget=true,grainTarget=true
    private var revision:UInt64=0
    public init() {}
    /// Diagnostic/test only: starts the mint counter at `revision`, already initialized on `epoch` (an epoch change would reset it to 0), so the overflow refusal is reachable. The renderer never uses it.
    public init(diagnosticStartingRevision revision:UInt64,epoch:UInt64) {self.revision=revision;self.epoch=epoch}
    /// The snapshot-mint counter (the revision of the most recent mint; 0 before the first). Read-only: no mint, no advance.
    public var mintedRevision: UInt64 { revision }
    public mutating func reset() {self=Self()}
    /// The exact sharp/grain TARGET configuration for a freeze-time activation pin (the stored targets,
    /// never a guess from runtime state). Read-only: no mint, no revision advance.
    public var lookPinTargets: (sharp: Bool, grain: Bool) { (sharpTarget, grainTarget) }
    /// The epoch this producer is initialized on (set by the first snapshot() of the epoch), nil after
    /// a reset before the first mint. Read-only: the freeze getter refuses a nil/stale value instead of
    /// minting a snapshot to find out.
    public var initializedEpoch: UInt64? { epoch }
    public mutating func setTargets(sharp:Bool,grain:Bool) {
        sharpTarget=sharp;grainTarget=grain
        self.sharp.setTarget(sharp);self.grain.setTarget(grain)
    }
    public mutating func sceneFeed(_ feed:PhotonSceneFeed,epoch expected:UInt64,now:Double,position:Double?)throws {
        guard epoch==expected else {throw Failure.staleEpoch}
        guard now.isFinite,now>=0 else {throw Failure.invalidTime}
        try sharp.sceneFeed(feed,now:now)
        try grain.sceneFeed(feed,now:now,position:position,estimatedFrameNumber:nil,cachePaused:false)
        feedPresent=feed.hasFeed
    }
    /// The E0 reservation of the NEXT mint, captured by the renderer under its lock (pure guard in GorAVCore). nil = photon inactive / stale activation / not initialized on this epoch / counter exhausted.
    public func reserveNextMint(photonEnabled:Bool,activationEpoch:UInt64?,epoch:UInt64)->PhotonExportNextMintReservation? {
        PhotonExportNextMintReservation.capture(photonEnabled:photonEnabled,activationEpoch:activationEpoch,epoch:epoch,producerEpoch:self.epoch,
                                                token:token,mintedRevision:revision,sharpTarget:sharpTarget,grainTarget:grainTarget)
    }
    /// `reservation` (E0 probe only; nil = every normal present/export mint, behavior unchanged): compare-and-consume against this producer's
    /// state BEFORE any mutation (including the epoch-change reset), so a stale reservation mints nothing and changes nothing.
    public mutating func snapshot(epoch next:UInt64,sourceWidth:Int,sourceHeight:Int,
                                  outputWidth:Int,outputHeight:Int,position:Double,now:Double,pictureWidth:Double?=nil,pictureHeight:Double?=nil,
                                  reservation:PhotonExportNextMintReservation?=nil)throws->PhotonProducerSnapshot {
        if let reservation,let why=reservation.stale(token:token,epoch:next,producerEpoch:epoch,mintedRevision:revision,sharpTarget:sharpTarget,grainTarget:grainTarget) {
            throw Failure.staleReservation(why)
        }
        guard PhotonExportNextMintReservation.nextRevision(revision) != nil else {throw Failure.revisionExhausted}
        guard [sourceWidth,sourceHeight,outputWidth,outputHeight].allSatisfy({$0>0 && $0<=16384}) else {throw Failure.invalidRaster}
        guard now.isFinite,now>=0,position.isFinite else {throw Failure.invalidTime}
        if epoch != next {
            let targets=(sharpTarget,grainTarget)
            self=Self();epoch=next
            sharp.fileLoaded();try grain.fileLoaded(now:now)
            setTargets(sharp:targets.0,grain:targets.1)
        }
        try sharp.setRaster(sourceHeight:Double(sourceHeight),outputPictureHeight:pictureHeight ?? Double(outputHeight))
        try grain.setRaster(sourceWidth:Double(sourceWidth),sourceHeight:Double(sourceHeight),outputPictureWidth:pictureWidth ?? Double(outputWidth))
        grain.clock.timePosition(position,cachePaused:false)
        _=try sharpPublisher.publish(sharp.parameters)
        _=try grainPublisher.publish(grain.parameters)
        _=try grainPublisher.grainBucket(grain.clock.bucket)
        revision=PhotonExportNextMintReservation.nextRevision(revision)!   // guarded above (no wrap)
        return PhotonProducerSnapshot(token:token,epoch:next,revision:revision,sourceWidth:sourceWidth,sourceHeight:sourceHeight,
            outputWidth:outputWidth,outputHeight:outputHeight,sharp:sharpPublisher.current,grain:grainPublisher.current,
            pictureWidth:pictureWidth ?? Double(outputWidth),pictureHeight:pictureHeight ?? Double(outputHeight),hasSceneFeed:feedPresent,
            sharpEnabled:sharp.enabled,grainEnabled:grain.enabled,sharpTarget:sharpTarget,grainTarget:grainTarget)
    }
}

/// Created only after the command buffer finishes successfully. Header metadata
/// is supplied separately by the host, not guessed by this producer.
public struct PhotonPresentedTelemetry: Sendable {
    public let snapshot:PhotonProducerSnapshot
    public let frameSequence:UInt64
    public init(snapshot:PhotonProducerSnapshot,frameSequence:UInt64) {self.snapshot=snapshot;self.frameSequence=frameSequence}
    public var rows:[String] {
        let s=snapshot
        func f(_ value:Double?)->String {value.map{String(format:"%.6f",$0)} ?? "unavailable"}
        return ["photon\tGPU completed | sharp "+(s.sharpEnabled ? "on":"off")+" | grain "+(s.grainEnabled ? "on":"off")+" | "+(s.hasSceneFeed ? "scene feed":"no scene feed"),
                "sharp\tamount "+f(s.sharp["PHOTON_SHARP_AMOUNT"])+" | factor "+f(s.sharp["PHOTON_SHARP_FACTOR_RENDERED"]),
                "grain\tamount "+f(s.grain["GR_AMOUNT"])+" | strength "+f(s.grain["BASE_STRENGTH"])+" | bucket "+f(s.grain["GR_ANIM_BUCKET"])]
    }
}
