// EmbeddedPreparedShotTests/StereoLookNativeBridgeTests.swift
// XCTest cases that withhold the native-stereo capability unless the live session and the receipt agree.
// Uses: AppKit, Foundation, GorAVEmbeddedShell, GorAVFFmpegAdapter, GorAVPlaybackCore, XCTest
// Engine: gorav
#if canImport(AppKit)
import AppKit
import XCTest
import GorAVEmbeddedShell
import GorAVFFmpegAdapter
import GorAVPlaybackCore

/// 199dn 5B: the native-stereo capability is withheld unless the live session and
/// the receipt agree. NOT_RUN on Linux (AppKit); written for the Mac loop.
@MainActor
final class StereoLookNativeBridgeTests: XCTestCase {
    private func receipt(original: String = "m", playback: String = "m", prepared: Bool = false,
                         attached: Bool = false, index: Int = 0, w: Int = 3840, h: Int = 1920) -> NativeStereoEntryReceipt {
        NativeStereoEntryReceipt(originalMediaID: original, playbackMediaID: playback, prepared: prepared,
            evidence: NativeStereoEntryEvidence(identity: ActiveMediaInventoryIdentity(sourceID: "m", session: 1, revision: 1, presentationEpoch: 1),
                selectedVideoIndex: index, uncroppedWidth: w, uncroppedHeight: h, pixelAspect: nil,
                pixelAspectOrigin: nil, attachedPicture: attached))
    }
    private func admit(_ s: GorAVEmbeddedSession, _ r: NativeStereoEntryReceipt, source: String = "m", id: UUID = UUID()) -> StereoLookRestrictedProjectionAdmission? {
        StereoLookNativeBridge.restrictedAdmission(session: s, receipt: r, admissionID: id, originSession: UUID(),
            source: source, sourceGeneration: 1, acceptanceEpoch: 1, acceptedStoreRevision: 1, sourceFormat: .vr180SBS)
    }
    func testReceiptRuleRefusesPreparedWrongSourceAttachedAndBadGeometry() {
        XCTAssertTrue(StereoLookNativeBridge.receiptAdmissible(receipt(), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(prepared: true), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(playback: "p"), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(), source: "other"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(attached: true), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(index: -1), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(w: 0), source: "m"))
        XCTAssertFalse(StereoLookNativeBridge.receiptAdmissible(receipt(h: 0), source: "m"))
    }
    func testNeverOpenedSessionMakesAnyReceiptStaleSoNoCapability() {
        let s = GorAVEmbeddedSession(hostView: NSView(frame: .zero), runID: "bridge-stale")
        XCTAssertNil(admit(s, receipt()))
        XCTAssertNil(admit(s, receipt(prepared: true)))
        XCTAssertNil(admit(s, receipt(), source: "other"))
        XCTAssertNil(admit(s, receipt(attached: true)))
    }
}
#endif
