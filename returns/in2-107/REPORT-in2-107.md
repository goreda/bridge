# in2-107: options table, carry or drop cue settings and regions at load (D5 of in2-99). Lab: in2. No pick.
Bridge last read 2026-12-09 05:38 UTC (tip 3721d2bb). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux, Swift 6 mode. Darwin and the presenter NOT_RUN. No product file patched and no diff shipped: the options were built as throwaway module copies (stack 2 base) to measure, they are not proposals and are not in the archive. Sources read: snapshots/LATEST/gorav/Sources/GorAVSubtitles (SubtitleCue, SubtitleTrack, SubtitlePlan compute, VTTParser), in2-99, in2-97, in2-92.

## Today
VTTParser.parseDocument returns cues plus a parallel Document.cueInfo (settings, identifier) and Document.regions. parse(text) and every consumer of SubtitleCue see cues only. SubtitleTrack.load does not route .vtt (in2-76 F9), so no plan is built from a .vtt. contentID hashes cues (index, ms times, style name with a presence flag, lines), styles, PlayRes (presence and value), findings; not settings or regions (SubtitlePlan.swift:160-190).

## (a) What a viewer loses if settings and regions are dropped at load (spec text: in2-88 index.bs 2027+)
| setting | what it does | with it dropped |
| vertical:rl / lr | vertical text layout (for example Japanese) | drawn horizontally |
| line:n or n% (and ,start/center/end) | vertical offset of the cue box | the cue sits at the viewer's global subtitle position (presenter setSubtitlePosition), so a cue meant for the top shows over the bottom text |
| position:n% (and ,align) | horizontal placement | centred |
| size:n% | box width | full safe width |
| align:start/center/end/left/right | text alignment | centred (the presenter labels are centre-aligned) |
| region:id plus the REGION block (width, lines, anchors, scroll:up) | a shared box, roll-up captions | no region |
Also: cues that overlap with different placements collapse to the latest-starting one (SubtitleSchedule.activeCue), so two speakers at two positions show as one. Text, timing and line breaks survive. ASS already reports what it drops (unsupportedOverrides, hashed into the id); SRT has nothing to drop.

## (b) Options and what each touches (EXECUTED = built and run; the rest read)
| option | files that change | contentID and plan | in2-83 / in2-89 tests |
| N nothing (today) | none | none | t89 42 PASS 0 FAIL, t83 differential 0 differences: baseline |
| E1 new field on SubtitleCue (init param default nil, VTT sets it when any setting is present) | SubtitleCue.swift (field, init), VTTParser.swift (1 line); SubtitlePlan.swift only if hashed; the field travels in CueOutputEvent.appeared(cue:) and the consumer's Active.cue to the presenter without an API change (read) | E1a not hashed: ids unchanged, a settings-only edit keeps the id. E1b hashed only when non-nil: SRT, ASS ids byte-identical (fd7ba760..., 2f2766db...), VTT ids with settings change. E1c presence flag always: every id changes, SRT 44c8d7f0..., ASS 523fdda9... | all 9 programs build unchanged (48 SubtitleCue( call sites, init default); t89 42/0 and t83 output byte-identical in E1a, E1b, E1c; SubtitlePlanTests 44 PASS, controller 22, track 24, srt, ass all green and equal. Changes: cue == cue is false when only settings differ (E1a: ids none==align-start equal, == false) |
| E2 side table on Track (cueSettings: [Int: CueSettings], init default [:]) | SubtitleTrack.swift (struct, init, and a .vtt branch of load that does not exist yet); the presenter and consumer get only SubtitleCue, so they need a new lookup or a changed API (read, NOT_RUN); SubtitlePlan.swift and SubtitleController.swift if hashed (3 compute call sites) | E2a not hashed: ids unchanged. E2b hashed only when the table is non-empty: SRT, ASS ids byte-identical (build and run), a non-empty table changes the id (51dbdb26... empty, e1335e2f... align:end, f3a63b4f... align:start) | same results as E1: all programs build (11 Track( sites, default argument), 0 differing output |
| E3 drop, but report (new plan finding listing the dropped setting names per cue index) | SubtitlePlan.swift (PlanFinding, compute), new Track field | findings are hashed (gdb F2 in SubtitlePlan.swift), so a file with settings gets a different id than the same cues without | NOT_RUN, no prototype; shape follows unsupportedOverrides |
Baseline outputs for all rows, for each prototype: out/<E0|E1a|E1b|E1c|E2a|E2b>/run-*.txt. vtt-parser and cue-output programs show the same fixture FAILs in every row (fixture dirs absent from the bridge, in2-95), so they do not discriminate.
in2-89 tests read Document.cueInfo (5 lines). E1 and E2 kept cueInfo as is. An option that MOVED the data out of cueInfo would change those checks: not built.

## (c) Which option keeps the SRT and ASS paths unchanged
- ids and tests: N, E1a, E1b, E2a, E2b (SRT and ASS contentID byte-identical, EXECUTED). E1c changes every id, SRT and ASS included; no test fails, because no test holds a hex id.
- code: E1 touches the cue type that all three parsers and 48 call sites use (default argument keeps them compiling, EXECUTED). E2 touches Track only; SRT and ASS pass the default.
- Precedent in the file: PlayRes is render-relevant and was added to the id (P5-1); styleName is hashed with a presence flag (P5-2). Hashing settings (E1b, E2b) follows P5-1; not hashing means a placement-only edit keeps the same id and the same revision identity. Both are goreda's call; I picked neither.

## Not run / limits
Darwin; the presenter and any consumer (so nothing here shows a viewer the effect); a .vtt loaded through Track (no route); an E3 prototype; the prototype hash function (String(describing:)) was a stand-in for measurement, not a design. No pick.
