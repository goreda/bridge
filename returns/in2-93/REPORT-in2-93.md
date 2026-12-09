# in2-93 readers of a cue with no text lines (in2-89 hunk 3). Lab: in2.
Bridge last read 2026-12-09 03:05 UTC (tip 4cc3acd6). Standing queue approval, bridge only, no chat message, no repo writes.
Module under test: snapshots/LATEST/gorav/Sources/GorAVSubtitles (13 files) plus returns/in2-89 after/VTTParser.swift (copy in module-src-LATEST-plus-in2-89-VTT/). Swift 6.0.3 on Linux, built and run in Swift 6 and 5 (outputs identical).

## Result
No reader in the public module crashes or misbehaves on lines == []. One reader OUTSIDE the module list, the presenter, is likely to draw an empty box (NOT_RUN: AppKit, macOS). One proposed one-line hunk, not applied.

## How an empty cue is made
Only VTTParser after in2-89 (VTTParser.swift, the textLines line near 196 (LATEST numbering): textLines = Array(block[(k+1)...]) is [] when the timing line ends the block). ASSParser.swift:201-207 and SRTParser refuse empty text (missingText), so until in2-89 NO source produced a cue with zero lines. ASS gives [""] never []. VTT is not wired into SubtitleTrack.load (SRT and ASS only, SubtitleTrack.swift:49,52) or the sidecar session; a VTT track reaches the module only if the caller builds a Track by hand (what the probe does, format "vtt").

## Readers (a)(b)
| Reader | file:line | Empty lines [] does |
| --- | --- | --- |
| SubtitleCue.text | SubtitleCue.swift:26 | joined gives ""; same as [""]. No caller inside the module. |
| SubtitlePlanContentID | SubtitlePlan.swift:171 | for-loop runs 0 times: nothing fed. [] vs [""] vs ["x"] vs ["",""] give 4 different ids (E03). Stable (E04). |
| SubtitlePlan.init, schedule | SubtitlePlan.swift:236-238, SubtitleSchedule.swift:17 | use times and index only: no issue, no finding (E05). |
| SubtitlePlan.overlay | SubtitlePlan.swift:334-348 | returns .cue with lines [] (E06). Winner rule is start time only, so an empty cue starting later than a text cue that covers the same time wins and suppresses it (E08: text cue 0..10, empty cue 2..4, at 3 the winner is the empty one, suppressed=[1]; at 5 the text cue shows again). Same in SubtitleSchedule.activeCue (E10). That is the existing latest-start rule, not a crash; the presenter side decides what an empty winner means. |
| SubtitleController | SubtitleController.swift:83, 95 | activeCue and identity returned normally (E11). |
| SubtitleCueOutput, Delivery, Consumer | SubtitleCueOutput.swift:78, SubtitleCueDelivery.swift:78 | appeared/disappeared events carry the cue; consumer stores it, text "" (E12, E13). No first/last/index on lines anywhere. |
| SubtitlePlanProducer | SubtitlePlan.swift:276-300 | new id on update from [] to [""] (E14). |
| Sidecar plan and session | SubtitleSidecarPlan.swift, SubtitleSidecarSession.swift | never read cues or lines (grep: no .lines, no .text, no VTT). |
Scale: 20000 empty cues, id plus schedule under 1 s, 0 issues (E15).

## Outside the list: presenter (archive/gor vendor tree, not the public module)
GorAVMetalPresenter/core/MetalPresenter.swift:93-96 sets stringValue = primary?.text ?? "" and isHidden = (primary == nil). A cue with no lines is non-nil, so the label is shown with text "" and drawsBackground = true, backColor black 65% (line 87-88). Expected: an empty or padding-only dark strip while the empty cue is active. NOT_RUN: needs macOS AppKit; not observed. The layout code (about lines 124-130) measures a shown label and returns nil if the measured height is not above 0; how an empty string measures needs a Mac to see.
Proposed hunk (PRESENTER-PROPOSED.diff, NOT applied, file-level paths a/ b/ MetalPresenter.swift): hide the label when lines is empty. Forward and reverse cmp EXECUTED on a copy. Not built: AppKit.

## Probes (c) EXECUTED
probes93.swift, probes93-out-swift6.txt, probes93-out-swift5.txt (diff empty). Rows E01..E15. Fixtures INVENTED.

## Notes
- E01b: after hunk 3 a blank line ends the empty payload, the next cue loads normally.
- Decision for the owner, not mine: whether an empty cue should win over an earlier text cue (E08) or be skipped by overlay and activeCue. Default left unchanged.
- LATEST is flagged stale in snapshots/README.md; the card names it. Files compared: its subtitle files are the base of the in2-90 stack.
- NOT_RUN: macOS build, presenter behaviour, any on-screen check.
