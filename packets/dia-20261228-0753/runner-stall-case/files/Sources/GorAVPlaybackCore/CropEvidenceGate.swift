import Foundation

// R9 (all-source crop): the fence and the cadence in front of the copy.
//
// Three rules, all pure and all cheap:
//   1. isPollDue(clock:) answers before anyone copies a plane, so a caller that polls at frame
//      rate still copies at the bounded interval, not once per frame.
//   2. Only DISTINCT ADVANCING frames vote. The pump counts one vote per poll, so polling the same
//      retained frame three times would satisfy a three-frame agreement with one picture. A frame
//      whose handle and pts repeat the last accepted one is skipped, and so is a frame that goes
//      backwards; neither reaches the pump.
//   3. The fence is against the owner's AUTHORITATIVE identity, not against the last frame seen.
//      Adopting whatever arrived last would let an old frame from the previous source re-establish
//      itself after the switch (A, B, A). The owner supplies the identity of the load it currently
//      has open; a frame whose identity differs is refused and never becomes current. An unknown
//      authoritative identity refuses every frame: the gate cannot verify what it cannot name.
//
// The emitted suggestion goes to the shared acceptance path (CropController / CropStage); this type
// applies nothing itself, so there is exactly one place that sets a crop.

public struct CropEvidenceGate {
    public let minInterval: Double
    public let requiredAgreement: Int

    /// The authoritative identity the current agreement run belongs to.
    public private(set) var acceptedIdentity: CropFrameEvidence.Identity?
    /// Authoritative identity changes seen; each one discarded a partial run.
    public private(set) var identitySwitches = 0
    /// Frames refused because their identity is not the authoritative one.
    public private(set) var rejectedStale = 0
    /// Frames refused because the owner supplied no authoritative identity.
    public private(set) var rejectedUnverified = 0
    /// Frames skipped because they do not advance (same handle and pts, or an older pts).
    public private(set) var repeatsSkipped = 0
    /// Polls answered false by the cadence rule before any plane was copied.
    public private(set) var suppressedByCadence = 0

    private var pump: CropDetectionPump
    private var lastPollClock: Double?
    private var lastAccepted: (handle: UInt64, pts: Int64?)?
    private var pending: CropFrameEvidence?

    public init?(minInterval: Double, requiredAgreement: Int) {
        guard let pump = CropDetectionPump(minInterval: minInterval,
                                           requiredAgreement: requiredAgreement) else { return nil }
        self.minInterval = minInterval
        self.requiredAgreement = requiredAgreement
        self.pump = pump
    }

    /// True when a poll is due at `clock`. Nothing is copied and no state moves.
    public mutating func isPollDue(clock: Double) -> Bool {
        guard clock.isFinite else { return false }
        if let last = lastPollClock, clock - last < minInterval {
            suppressedByCadence += 1
            return false
        }
        return true
    }

    /// Feed one frame's evidence against the owner's authoritative identity. Returns the evidence
    /// and the suggestion the agreement run completed on, nil while the run is still short.
    /// A nil evidence means "the tap had nothing this tick" and never disturbs a run.
    public mutating func accept(clock: Double, evidence: CropFrameEvidence?,
                                authoritative: CropFrameEvidence.Identity?)
        -> (evidence: CropFrameEvidence, suggestion: CropSuggestion)? {
        guard clock.isFinite, let evidence else { return nil }
        guard let authoritative else { rejectedUnverified += 1; return nil }
        if acceptedIdentity != authoritative {
            if acceptedIdentity != nil { identitySwitches += 1 }
            acceptedIdentity = authoritative
            pump = freshPump()
            pending = nil
            lastAccepted = nil
        }
        guard evidence.identity == authoritative else { rejectedStale += 1; return nil }
        let key = (handle: evidence.frame.handle, pts: evidence.frame.pts)
        if let last = lastAccepted, key.handle == last.handle,
           (key.pts ?? .min) <= (last.pts ?? .min) {
            repeatsSkipped += 1
            return nil
        }
        lastAccepted = key
        lastPollClock = clock
        pending = evidence
        guard let suggestion = pump.poll(clock: clock, plane: evidence.plane) else { return nil }
        guard let completing = pending else { return nil }
        return (completing, suggestion)
    }

    /// The init validated these same values, so the rebuild cannot fail; a nil here would be a
    /// programming error, not an input.
    private func freshPump() -> CropDetectionPump {
        CropDetectionPump(minInterval: minInterval, requiredAgreement: requiredAgreement)!
    }
}
