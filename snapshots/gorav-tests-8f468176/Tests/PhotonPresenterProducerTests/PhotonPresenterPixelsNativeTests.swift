// PhotonPresenterProducerTests/PhotonPresenterPixelsNativeTests.swift
// Native presenter pixel evidence.
// Uses: GorAVTestPixelEvidence
// Engine: none
import XCTest
import GorAVTestPixelEvidence
#if canImport(Metal) && canImport(QuartzCore)
import Metal
import QuartzCore
import GorAVPlaybackCore
@testable import GorAVMetalPresenter

final class PhotonPresenterPixelsNativeTests:XCTestCase {
    func testActualRendererOffscreenConsumesProducer() throws {
        let renderer=try MetalRenderer()
        XCTAssertTrue(renderer.beginSession(sessionID:"photon-native",generation:1))
        let identity=FrameIdentity(sessionID:"photon-native",sessionGeneration:1,sequence:1,
            surfaceRevision:renderer.currentSurfaceRevision,ptsSeconds:1)
        var bytes=[UInt8](repeating:0,count:64*48*4)
        for y in 0..<48 {for x in 0..<64 {
            let i=(y*64+x)*4,v=UInt8(80+(x*3+y*2)%100)
            bytes[i]=v;bytes[i+1]=v;bytes[i+2]=v;bytes[i+3]=255
        }}
        guard case .ok = renderer.upload(rgba:bytes,width:64,height:48,identity:identity) else {
            return XCTFail("actual source upload refused")
        }
        guard let original=renderer.readbackNative(identity:identity) else{return XCTFail("baseline readback")}
        // 199co evidence: typed artifacts + numeric diff; assertions below are
        // additive, nothing above is weakened. Off-platform the helper returns
        // typed absence and this test fails loudly instead of passing blind.
        let evidenceDir=URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("pixel-evidence")
        func requirePNG(_ receipt:ReadbackReceipt,_ label:String) throws {
            let bytes=try XCTUnwrap(receipt.bytes,"\(label) receipt carried no bytes")
            switch PixelEvidence.writePNG(bytes,width:receipt.width,height:receipt.height,label:label,order:.rgba,directory:evidenceDir) {
            case .success(let url): print("PIXEL-EVIDENCE \(label): \(url.path) sha=\(receipt.sha256)")
            case .failure(let e): XCTFail("\(label) pixel evidence unavailable: \(e)")
            }
        }
        try requirePNG(original,"photon-native-original")
        XCTAssertTrue(renderer.setPhotonProducerEnabled(true))
        XCTAssertNil(renderer.completedPhotonTelemetry(),"setter cannot fabricate presented telemetry")
        guard let processed=renderer.readbackNative(identity:identity) else{return XCTFail("processed readback")}
        XCTAssertNotEqual(original.bytes,processed.bytes,"real shared renderer graph must change output pixels")
        let opBytes=(try XCTUnwrap(original.bytes),try XCTUnwrap(processed.bytes))
        switch PixelEvidence.diff(opBytes.0,opBytes.1) {
        case .success(let d):
            XCTAssertGreaterThan(d.differingPixels,0,"processed output must differ numerically, not only by array identity")
            print("PIXEL-EVIDENCE original-vs-processed differing=\(d.differingPixels)/\(d.pixelCount) maxDelta=\(d.maxChannelDelta) meanAbs=\(d.meanAbsChannelDelta)")
        case .failure(let e): XCTFail("numeric diff unavailable: \(e)")
        }
        try requirePNG(processed,"photon-native-processed")
        switch PixelEvidence.writeDiffPNG(opBytes.0,opBytes.1,width:original.width,height:original.height,label:"photon-native-original-vs-processed",directory:evidenceDir) {
        case .success(let url): print("PIXEL-EVIDENCE diff-image: \(url.path)")
        case .failure(let e): XCTFail("diff-image evidence unavailable: \(e)")
        }
        XCTAssertNil(renderer.completedPhotonTelemetry(),"offscreen is not onscreen completion")
        XCTAssertTrue(renderer.setPhotonProducerEnabled(false))
        guard let restored=renderer.readbackNative(identity:identity) else{return XCTFail("restored readback")}
        XCTAssertEqual(original.bytes,restored.bytes,"disabled output must retain original path")
        let orBytes=(try XCTUnwrap(original.bytes),try XCTUnwrap(restored.bytes))
        switch PixelEvidence.diff(orBytes.0,orBytes.1) {
        case .success(let d): XCTAssertTrue(d.identical,"restored output must be numerically identical: differing=\(d.differingPixels) maxDelta=\(d.maxChannelDelta)")
        case .failure(let e): XCTFail("numeric diff unavailable: \(e)")
        }
        try requirePNG(restored,"photon-native-restored")
        switch PixelEvidence.writeDiffPNG(orBytes.0,orBytes.1,width:original.width,height:original.height,label:"photon-native-original-vs-restored",directory:evidenceDir) {
        case .success(let url): print("PIXEL-EVIDENCE diff-image: \(url.path)")
        case .failure(let e): XCTFail("diff-image evidence unavailable: \(e)")
        }
    }
}
#endif
