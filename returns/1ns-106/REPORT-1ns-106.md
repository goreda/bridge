# REPORT 1ns-106: who consumes the cue index and the content id. Read-only. Base: bridge main c8af183c; snapshot a8153e1a (the pre-fix public text; in2-72 reviewed the pinned LATEST/gorav copy 74195407, line numbers noted where they differ). Swift NOT_RUN; all claims are greps/reads of the public snapshots only.

## (a) Readers of SubtitlePlanContentID and of cue.index (file:line, a8153e1a)
SubtitlePlanContentID.compute is called at:
- SubtitleController.swift:42 (selectPrimary) and :49 (selectSecondary); results stored :32-33, read :97 (activeCueIdentity).
- SubtitlePlan.swift:269 (SubtitlePlanProducer.makePlan -> SubtitlePlanRevision.contentID).
- SubtitlePlanTests.swift:30 and :32 (tests).
cue.index is read at:
- SubtitlePlan.swift:149 (contentID hashes c.index; :166 in the pinned 74195407 copy), :223 (duplicateCueIndices finding), :332 (suppression lists in OverlayAnswer.cue).
- SubtitleController.swift:98 (CueIdentity.cueIndex; type declared :13-20; the file's own docstring :5 states the design goal "cue identity (trackContentID, cue.index) survives any number of reloads").
- SubtitleCueOutput.swift:13,:15 (appeared/disappeared events carry CueIdentity), :36-37 (current identity per slot), :70 (poll), :74,:78 (transitions).
- SubtitleCueDelivery.swift:60 (Active.identity), :79 (set), :82-83 (clear when identity matches).
- SubtitleSchedule.swift:103,:113 (outOfOrder / overlap findings report cue.index).
- SubtitleCue.swift:18 (stored property).
- Tests: SRTTests.swift:30,:32; ASSTests.swift:54,:57; SubtitlePlanTests.swift:178,:181; SubtitleTrackTests.swift:83,:97.
- SubtitleSidecarSession.swift: reads neither contentID nor cue.index (grep: no hits).
Index PRODUCERS: SRTParser.swift:45 `Int(lines[i])!` (file number - the pre-fix line in2-72 replaces with the running counter), VTTParser.swift:202 (`doc.cues.count + 1`, already a running counter), ASSParser.swift:212 (ASS has no cue numbers in the file; index is parser-assigned sequencing).

## (b) A sidecar numbered 5,6,7, before vs after in2-72, per consumer
- content id (SubtitlePlan.swift:149/:166): YES, changes - the hashed indices become 1,2,3, so the file's contentID differs from its pre-fix value and now equals the contentID of the same cues numbered 1,2,3.
- cue identity (SubtitleController.swift:97-98): YES, changes - both components change (trackContentID via the contentID, cueIndex via the counter), so every cue's CueIdentity differs from its pre-fix value.
- delivery dedupe (SubtitleCueOutput/SubtitleCueDelivery): logic keyed on identity equality; values change per above, transitions within one build behave the same. YES (values), logic unchanged.
- schedule findings (:103,:113) and suppression lists (:332): YES, the reported index values change 5,6,7 -> 1,2,3.
- duplicateCueIndices (:223): NO change (indices still unique).
- contentID-keyed cache/dedupe: CANNOT TELL from the public text - the producer regenerates a new generation per makePlan (SubtitlePlan.swift:264-274) and no public contentID-keyed cache exists; presenter-side caching is outside these files.

## (c) Public test depending on a file index other than 1..n
NO. Every snapshot test uses 1..n (SRTTests p1: 1,2; ASSTests p1: 1,2; plan/track tests build synthetic cues 1..3). The 5,6,7 case exists only inside returns/in2-72 (its n3 test), not in any public snapshot.

## (d) A caller reloading the same file twice
Before AND after the fix, a reload of the same file re-parses deterministically to the same indices (5,6,7 before; 1,2,3 after), so the same-file reload sees equal content ids and equal cue identities both ways - the fix does not change same-file reload behavior, matching the SubtitleController.swift:5 goal. Two cross-version consequences: (1) after an upgrade, the same file's contentID and identities differ from the pre-fix values, so anything persisted across the upgrade stops matching; (2) two DIFFERENT files with identical cue content but different number lines now produce the same contentID and the same cue indices (before the fix they differed), so any consumer keying across files on CueIdentity/contentID would collide; the public consumers are per-track, so the collision is only reachable through caller-side cross-file keying - cannot tell further from the public text.

## (e)
Nothing here touches or reveals the private tree; every citation above is a public snapshot file.

Swift and macOS NOT_RUN (prerequisite: a Swift run before any behavior claim is treated as executed).
