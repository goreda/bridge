// GorAVEmbeddedShell/StereoLookNativeBridge.swift
// Public bridge that issues the restricted native-stereo projection admission only from a live embedded session and its receipt.
// Uses: Foundation, GorAVFFmpegAdapter, GorAVPlaybackCore
// Engine: gorav
#if canImport(AppKit)
import Foundation
import GorAVFFmpegAdapter
@_spi(NativeStereoAdmission) import GorAVPlaybackCore

// 199dn item 5B: the only public door to the restricted native projection
// capability for the host app. The app (Sources/gor) must not import the
// admission SPI, so this bridge issues the token, but never from caller facts
// alone: it requires the LIVE embedded session and the receipt it issued, and
// takes every source-evidence field (source id, inventory session/revision,
// presentation epoch, selected video index, uncropped size) from that receipt,
// not from the caller. The caller supplies only the origin/epoch/revision fence
// it already validated against the Store and its owner batch.
// This is an API-shape gate against accidental misuse, not authentication:
// hostile code that opts into the SPI is out of scope, as for the token itself.
@MainActor public enum StereoLookNativeBridge {
    public enum SourceFormat: Equatable, Sendable { case vr180SBS, vr180TB }

    /// Pure receipt rule (no session): original, non-prepared, matching source,
    /// not an attached picture, positive selected-video geometry.
    public static func receiptAdmissible(_ receipt: NativeStereoEntryReceipt, source: String) -> Bool {
        let f = receipt.evidence
        return !receipt.prepared && receipt.originalMediaID == receipt.playbackMediaID &&
            source == receipt.playbackMediaID && !f.attachedPicture &&
            f.selectedVideoIndex >= 0 && f.uncroppedWidth > 0 && f.uncroppedHeight > 0
    }

    public static func restrictedAdmission(
        session embedded: GorAVEmbeddedSession, receipt: NativeStereoEntryReceipt,
        admissionID: UUID, originSession token: UUID, source: String, sourceGeneration: UInt64,
        acceptanceEpoch: UInt64, acceptedStoreRevision: UInt64, sourceFormat: SourceFormat
    ) -> StereoLookRestrictedProjectionAdmission? {
        let f = receipt.evidence
        // Current original-source evidence: the session re-derives the receipt.
        guard embedded.nativeStereoEntryIsCurrent(receipt),
              receiptAdmissible(receipt, source: source)
        else { return nil }
        return StereoLookRestrictedProjectionAdmission(
            session: token, source: source, sourceGeneration: sourceGeneration,
            acceptanceEpoch: acceptanceEpoch, acceptedStoreRevision: acceptedStoreRevision,
            sourceFormat: sourceFormat == .vr180TB ? .vr180TB : .vr180SBS,
            sourceID: f.identity.sourceID, sourceInventorySession: f.identity.session,
            sourceInventoryRevision: f.identity.revision,
            sourcePresentationEpoch: f.identity.presentationEpoch,
            selectedVideoIndex: f.selectedVideoIndex,
            uncroppedWidth: f.uncroppedWidth, uncroppedHeight: f.uncroppedHeight,
            admissionID: admissionID)
    }
}
#endif
