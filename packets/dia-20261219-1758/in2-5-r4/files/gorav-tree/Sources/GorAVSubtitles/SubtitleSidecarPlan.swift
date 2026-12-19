// 199r-03 SUBTITLE-OWNER: authoritative sidecar selection policy + async load
// cancellation lifetime. Pure Swift value types, Linux-verifiable, no
// Foundation dependency, no file I/O, no discovery. Discovery stays with
// SubtitleAutoLoad; the session stays the cue/clock owner. This plan is the
// single authority for WHICH candidate a selector resolves to and for WHETHER
// an in-flight load completion may still land. Selection is typed and loud:
// an explicit request that the discovered set cannot honor is a typed
// refusal, never a silent fallback (same contract as AudioTrackPlan 199r-01).
//
// Wiring state: UNWIRED support seam. SubtitleSidecarSession adoption (its
// loadExactPrimary/select semantics map 1:1 onto this plan, and its ad-hoc
// revision/ticket pair maps onto SubtitleLoadLedger) is a separate claim on
// that existing shared file; until then this file changes no runtime
// behavior. The lab SubtitleSelectionPolicy is NOT edited or ported here;
// this is the gorav-native authority.


/// One playback slot as the selection layer needs it (mirrors
/// SubtitleController.Slot without dragging the controller into the policy).
