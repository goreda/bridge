import Foundation

/// TIMED-PLAN IMPLEMENTATION (u8r2) - gorav lanes L5/L6 producer side.
///
/// Status: IMPLEMENTATION of the accepted interface. gdb's Q1-Q5 engineering
/// decision was relayed 2026-11-01 ~02:25 +03 in two parts via coordination -
/// peer-attributed content, NOT verified by us against an authenticated gdb
/// record; an ENGINEERING decision by gdb's side as relayed, NOT an
/// owner/architect ruling; no deploy/live/default change is implied.
/// Split unchanged: gdb owns the CoreText rasterizer and the host/presenter
/// binding; this lane owns the timed plan, plan revision and source cue/style
/// data. SHARED L5/L6 completion holds until real rendering is verified.
///
/// Decisions as relayed via coordination (peer-attributed throughout,
/// unverified by us against an authenticated gdb record) and where this
/// unit implements them:
/// Q1 The revision PAIR is authoritative: contentID (FNV-1a-64 over the
///    length-prefixed canonical serialization) + producer-owned monotonic
///    generation with typed exhaustion. Implemented by SubtitlePlanRevision,
///    SubtitlePlanContentID, SubtitlePlanProducer (carried from p5).
/// Q2 The presenter seam echoes GENERATION ONLY over the existing three
///    points - verified at landed main 261b58e09531cc8ca3505424c760b3af592b0247:
///    PresenterOverlay.subtitlePlanRevision: UInt64?
///    (SurfaceContract.swift:395), setSubtitlePlanAuthority((FrameIdentity)
///    -> UInt64?)? (MetalPresenter.swift:462),
///    OverlayCompositeReceipt.compositedPlanRevision: UInt64?
///    (MetalRenderer.swift:169). contentID stays plan-side; a same-contentID
///    new generation is a NEW revision and must re-admit. This unit exposes
///    plan.presenterEchoRevision for exactly that echo; the seam itself is
///    gdb's and is NOT widened.
/// Q3 OPTION A evictThenBareNotify: presenter-side mechanics (verified
///    present in landed MetalRenderer.swift: typed stale eviction, bare
///    re-render). Producer-side obligation is only what this file already
///    guarantees: generations never reused within a lineage, exhaustion
///    typed-refused, reissue = new pair.
/// Q4 Half-open [start,end); single active render = latest-starting cue; a
///    typed finding reports the SUPPRESSED cue indices - no silent stacking
///    or line merging. Implemented: OverlayAnswer.cue carries
///    suppressedCueIndices.
/// Q5 PlayRes reference metrics: absent PlayRes uses the DECLARED default
///    384x288 and the plan reports usedDefaultPlayRes (receipt edge is
///    presenter-side). Layout/drawable-pixel scaling, margins and frame
///    pull-in are renderer-side (gdb). Implemented: plan.effectivePlayResX/Y
///    + plan.usedDefaultPlayRes. NOTE: contentID still hashes the RAW PlayRes
///    presence/values (P5-1); the declared default is render-time data, not
///    identity. Written against the CANDIDATE SurfaceContract seam
/// (l3-metal-presenter-r7-landing @ 3dfe096a, PresenterOverlay L383-398) -
/// NOT adopted, NOT bound; that candidate is on HOLD at gdb (Mac compile
/// errors, respin 7069096 pending review, also not canonical). The canonical
/// pin and the overlay-staleness ruling are still open. Nothing here reduces
/// the real ASS delivery scope: the requirements below name exactly what the
/// renderer must honor and what stays explicitly UNSUPPORTED.
///
/// p5 revision (2026-11-01): gdb bounded review of p4 (peer-attributed via
/// coordination, NOT ratified, tests are not a ruling):
/// - P5-1 PlayRes is render-relevant but was outside the identity: a
///   PlayRes-only change left contentID unchanged. PlayRes PRESENCE and
///   VALUES are now hashed (per-axis: present flag + exact value).
/// - P5-2 styleName nil and "" collapsed to the same hash (public init can
///   reach both; the parser normalizes empty to nil). Presence is now hashed
