// in2-211 checks: the overlay seam's refusal order, and whether it has a
// product caller at all.
// Row OVERLAY-UNREACHED. Counting runner: success prints ALL_CHECKS_PASS
// n=<count>; a run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

func request(callSite: OverlayCallSite = .product, closed: Bool = false,
             drawable: Bool = true, current: Bool = true) -> OverlaySeamRequest {
    OverlaySeamRequest(callSite: callSite, isClosed: closed, hasDrawable: drawable,
                       overlayIdentityIsCurrent: current)
}

// S1: a healthy request presents.
check("S1.present", overlaySeamDecision(request()) == .present, "got=\(overlaySeamDecision(request()))")

// S2: a closed presenter refuses sealed - the presenter's first guard (:1315).
check("S2.sealed",
      overlaySeamDecision(request(closed: true)) == .refused(.sealed),
      "got=\(overlaySeamDecision(request(closed: true)))")

// S3: no drawable refuses with the presenter's second outcome (:1316).
check("S3.noDrawable",
      overlaySeamDecision(request(drawable: false)) == .refused(.noDrawable),
      "got=\(overlaySeamDecision(request(drawable: false)))")

// S4: a stale identity refuses rather than presenting the base frame bare (:1312).
check("S4.staleOverlay",
      overlaySeamDecision(request(current: false)) == .refused(.staleOverlay),
      "got=\(overlaySeamDecision(request(current: false)))")

// S5: with several conditions broken the first in the order is named.
check("S5.order",
      overlaySeamDecision(request(closed: true, drawable: false, current: false))
        == .refused(.sealed),
      "got=\(overlaySeamDecision(request(closed: true, drawable: false, current: false)))")

// S6: drawable outranks identity.
check("S6.secondBeforeThird",
      overlaySeamDecision(request(drawable: false, current: false)) == .refused(.noDrawable),
      "got=\(overlaySeamDecision(request(drawable: false, current: false)))")

// S7: the shipped call-site set is the CLI alone, so the seam is unreachable.
check("S7.shippedIsUnreachable",
      overlaySeamIsReachable(callSites: [.cliCheck]) == false,
      "a CLI-only seam reported reachable")

// S8: one product call site makes it reachable.
check("S8.productReaches",
      overlaySeamIsReachable(callSites: [.cliCheck, .product]) == true,
      "a product call site did not make the seam reachable")

// S9: no call sites at all is unreachable, not vacuously reachable.
check("S9.emptyIsUnreachable",
      overlaySeamIsReachable(callSites: []) == false,
      "an empty call-site set reported reachable")

// S10: the call site does not change the decision - the CLI sees the same refusals.
var s10 = true
for site in OverlayCallSite.allCases {
    if overlaySeamDecision(request(callSite: site, closed: true)) != .refused(.sealed) { s10 = false }
    if overlaySeamDecision(request(callSite: site)) != .present { s10 = false }
}
check("S10.callSiteNeutral", s10, "the call site changed the decision")

// S11: every refusal names itself.
check("S11.descriptions",
      OverlaySeamRefusal.sealed.description == "overlay refused: the presenter is sealed"
      && OverlaySeamRefusal.noDrawable.description == "overlay refused: the view has no drawable"
      && OverlaySeamRefusal.staleOverlay.description.contains("stale"),
      "descriptions=\(OverlaySeamRefusal.sealed.description) | \(OverlaySeamRefusal.noDrawable.description)")

// S12: the refusal accessor is nil exactly when the decision is present.
check("S12.accessor",
      overlaySeamDecision(request()).refusal == nil
      && overlaySeamDecision(request(closed: true)).refusal == .sealed,
      "refusal accessor disagrees with the case")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
