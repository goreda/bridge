import Foundation
import GorAVCore

// Acceptance for the transfer card: a source transfer tag that is missing names itself as unresolved, instead of being
// reported as a value outside the qualified route. A transfer that IS present and outside the route keeps naming its value.
// Base arm: this file does not compile against the base PhotonExportReadback.swift, because Refusal.unresolvedTransfer
// does not exist there - red by construction.

var records: [(String, Bool, String)] = []
var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1 }
    records.append((name, ok, detail()))
}
func emit() {
    print("EVIDENCE n=\(records.count)")
    print("CLAIM existing-api=unchanged additions=Refusal.unresolvedTransfer")
    for (name, ok, detail) in records {
        print(ok ? "CHECK name=\(name) result=PASS" : "CHECK name=\(name) result=FAIL \(detail)")
    }
}

typealias Contract = PhotonExportReadbackContract

// The gate's answer for one set of tags: the refusal it threw, or nil when it qualified.
func refusal(matrix: Contract.SourceMatrix?, primaries: Contract.SourcePrimaries?, transfer: Contract.SourceTransfer?,
             hdr: Bool = false, edr: Bool = false,
             raster: PhotonExportRaster = PhotonExportRaster(width: 1920, height: 1080)) -> Contract.Refusal? {
    do {
        _ = try Contract.qualify(matrix: matrix, primaries: primaries, transfer: transfer,
                                 hdrSignalPresent: hdr, edrArm: edr,
                                 overlayPolicy: .includeComposited, outputRaster: raster)
        return nil
    } catch let r as Contract.Refusal {
        return r
    } catch {
        return nil
    }
}

// 1. a missing transfer tag is named as unresolved.
check("missing-transfer-names-unresolved",
      refusal(matrix: .bt709, primaries: .bt709, transfer: nil) == .unresolvedTransfer,
      "got \(String(describing: refusal(matrix: .bt709, primaries: .bt709, transfer: nil)))")

// 2. a missing transfer tag is NOT reported as a value outside the route.
check("missing-transfer-is-not-an-out-of-route-value",
      refusal(matrix: .bt709, primaries: .bt709, transfer: nil) != .transferOutsideQualifiedRoute("unknown"),
      "got \(String(describing: refusal(matrix: .bt709, primaries: .bt709, transfer: nil)))")

// 3. a transfer that is present and outside the route still names its own value.
check("out-of-route-transfer-keeps-its-value",
      refusal(matrix: .bt709, primaries: .bt709, transfer: .pq) == .transferOutsideQualifiedRoute("pq"),
      "got \(String(describing: refusal(matrix: .bt709, primaries: .bt709, transfer: .pq)))")

// 4. the matrix gate answers as it did.
check("unresolved-matrix-unchanged",
      refusal(matrix: nil, primaries: .bt709, transfer: .bt709) == .unresolvedMatrix,
      "got \(String(describing: refusal(matrix: nil, primaries: .bt709, transfer: .bt709)))")

// 5. the primaries gate answers as it did.
check("unresolved-primaries-unchanged",
      refusal(matrix: .bt709, primaries: nil, transfer: .bt709) == .unresolvedPrimaries,
      "got \(String(describing: refusal(matrix: .bt709, primaries: nil, transfer: .bt709)))")

// 6. the raster gate answers as it did.
check("invalid-raster-unchanged",
      refusal(matrix: .bt709, primaries: .bt709, transfer: .bt709,
              raster: PhotonExportRaster(width: 0, height: 1080)) == .invalidPlannedRaster,
      "got \(String(describing: refusal(matrix: .bt709, primaries: .bt709, transfer: .bt709, raster: PhotonExportRaster(width: 0, height: 1080))))")

// 7. the qualified route still qualifies.
check("qualified-route-still-qualifies",
      refusal(matrix: .bt709, primaries: .bt709, transfer: .bt709) == nil,
      "got \(String(describing: refusal(matrix: .bt709, primaries: .bt709, transfer: .bt709)))")

emit()
if fail == 0 { print("ALL_CHECKS_PASS n=\(pass)") } else { print("CHECKS_FAILED pass=\(pass) fail=\(fail)") }
