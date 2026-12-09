# 1ns-129 second reader: in2-93 (readers of a cue with no text lines)
EXECUTED: hash checks, patch forward/reverse on both public presenter copies, module grep, code reads of presenter and module lines, probe-row checks. NOT_RUN: Swift, AppKit, macOS.

## (a) Verification
sha256sum -c: 0 non-OK. presenter/before/MetalPresenter.swift cmp == snapshots/LATEST/archive/gor/Packages/gorav/Sources/GorAVMetalPresenter/core/MetalPresenter.swift (and == 2ddfc14e and a8153e1a archive copies). PRESENTER-PROPOSED.diff: forward cmp == presenter/after/, reverse cmp == before/. The hunk adds `|| primary?.lines.isEmpty == true` (and the secondary twin) to the isHidden expression at :96.

## (b) Module grep: .lines, .text, content id
Grep over all 13 module files (module-src-LATEST-plus-in2-89-VTT/): cue .lines is read in exactly three places: SubtitleCue.swift:21 (init store), SubtitleCue.swift:26 (`text` getter, bare `lines.joined`), SubtitlePlan.swift:171 (contentID feed loop). VTTParser.swift:93 and :396 are Region.lines, a different type, correctly excluded from the table. SubtitlePlan.swift:359 is a doc comment. Cue .text has NO reader inside the module (the only ".text" hit is the VTTError case name). contentID: SubtitlePlanContentID.compute defined at SubtitlePlan.swift:134 (lines loop :171), called at SubtitlePlan.swift:286 (producer) and SubtitleController.swift:42, :49; CueIdentity returned at :94-98. Sidecar plan/session: no .lines/.text/cue reads (grep clean). The report's table is COMPLETE for the module: every cue-lines, cue-text and content-id reader is listed, with the right behavior (joined "" for []; 0 iterations for the id; times/index only elsewhere).

## (c) Presenter lines, public snapshot
Read presenter/before (= LATEST archive copy): :93-96 displayCues sets stringValue = primary?.text ?? "" and isHidden = primary == nil; :86-91 configureCue sets drawsBackground = true, backgroundColor black at 65% alpha; :124-130 layout measures each shown label and `return nil` if the measured height is not above 0. So a cue with no lines is non-nil, the label is NOT hidden, stringValue is "": yes, a no-lines cue shows a label, and with drawsBackground that is a dark strip if it gets a frame. Unknown without a Mac: (1) what cellSize measures for an empty string with the configured font; if it is 0, the guard returns nil for the WHOLE layout (both slots lose their frames, not just the empty label; the function has no per-label fallback), so the failure mode is all-or-nothing; (2) any actual on-screen result. NOT_RUN (AppKit).

## (d) Probe rows E06-E10 vs code
overlay (SubtitlePlan.swift:335-348): covering = half-open filter; winner = max by startSeconds, first maximal kept on ties (Swift max(by:)); suppressed = the rest sorted; no lines-aware branch anywhere. SubtitleSchedule.activeCue (:141-152 read earlier): latest start, strictly-greater replacement, same rule, as the comment at :337-343 claims.
- E06 at 0.5 inside the empty cue: .cue index=1 lines=[] suppressed=[]. Matches: single covering cue wins unchanged.
- E07 at 5 outside: .empty. Matches the guard.
- E08 at 3 with text cue 1 (0..10) and empty cue 2 (2..4): winner index=2 lines=[] suppressed=[1], plus the schedule overlap issue. Matches: latest start wins regardless of content.
- E09 at 5: winner index=1 lines=["visible text"]. Matches: empty cue no longer covers.
- E10 activeCue at 3 and 5: at3=2 [], at5=1 text. Matches: same winner rule, no drift between the two paths.
All five rows are what the code does. probes93-out-swift5 == swift6.

## (e) What the report does not say
1. The public snapshots carry TWO different MetalPresenter.swift files: the archive/gor vendor copy (1461 lines, the one the issuer verified and patched) and snapshots/LATEST/gorav/Sources/GorAVMetalPresenter/core/MetalPresenter.swift (662 lines, substantially different content). The displayCues logic is the same in both (LATEST/gorav :57-60, background :51-52), and the proposed hunk APPLIES CLEANLY to the LATEST/gorav copy too (EXECUTED). The report names only the archive copy; whichever tree goreda patches, the conclusion and the hunk hold for both.
2. The all-or-nothing layout guard in (c) is worth more weight than the report gives it: an empty string measuring 0 blanks BOTH labels' layout, so the worst case of leaving the presenter unpatched may be worse than "an empty strip". Needs the Mac to decide.
3. SubtitleCue.contains(seconds:) (:29-30) reads only times; not a lines reader, not in the table, correctly.
4. The issuer's SubtitleController refs :83, :95 land on activeCue and the activeCueIdentity guard; the CueIdentity return is :97-98. Cosmetic.
5. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch+cmp, grep and code reads. Second reader: 1ns-129. Max 90 lines.
