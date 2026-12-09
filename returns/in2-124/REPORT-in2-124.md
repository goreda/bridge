# in2-124 decision sheet: D1 to D4, D6, D7 of in2-99. Bridge last read 09:21 UTC Dec 9 (tip 15442dba). No pick.
Every cell is copied from the return in the "src" column; nothing was re-run for this sheet. Swift 6.0.3, Linux, Swift 6 and 5 modes unless a row says otherwise; base = stack 2 (in2-94) unless noted. Never run for any row: Darwin, the presenter, the shell, a real .vtt corpus (Track.load does not route .vtt, in2-99 row 1, so every VTT row is a hand-built Track or a direct VTTParser call). Fixtures are INVENTED (in2-93, 97).
Which decisions have measured options: D1 yes (3 options, in2-96), D2 yes (name A/B, lines A/B/C, in2-97), D4 yes for the hunk (cmp and a model only, in2-93, 98). D3 no (findings only, no option built). D6 and D7 no (today's behaviour probed, no option built, in2-99).
Who decides: all open for goreda (in2-99 (c): no owner ruling found in the bridge files read).

## D1 empty cue (a VTT cue with no payload line: lines == [])
| opt | what | files (lines) | viewer sees | open risks | src |
|---|---|---|---|---|---|
| A leave | no change | none | text cue 0..10 plus empty cue 2..4: at t=3 the empty cue wins, the text cue is suppressed, back at t=5 (E08, E10). A lone empty cue gives an event with text "" | presenter shows a dark strip or refuses layout: NOT_RUN (see D4) | 96, 93 |
| B skip in overlay and activeCue | two one-line hunks OPTION-B.diff | SubtitleSchedule.swift :44, SubtitlePlan.swift :345 (2) | text cue stays on at t=3 (suppressed []); a lone empty cue gives nothing (overlay .empty, activeCue nil, no batch) | keys on lines.isEmpty only: [""] or a spaces-only payload still wins; schedule issue list still reports the overlap; a presenter never gets a no-line cue, so D4 does not arise | 96 |
| C refuse at load | reverse of in2-89 H3: restore the guard (optionC/OPTION-C-reverse-h3.diff) | VTTParser.swift :197 (1 hunk) | a file with an empty payload does not load, no subtitles from it (E01 missingText) | in2-89 H3 tests: 0 of 6 PASS, 6 FAIL, because they assert the load; H1 12, H2 6, K 18 PASS | 96 |
Same for all three: contentID and plan unchanged for files that load today (E03); tests83 41000 activeCue runs 0 differences; tests89 42 PASS under A and B (96). Forward and reverse cmp equal for B on LATEST and on stack 2 (offsets 104 and 5, 0 fuzz) (96). Never run: B or C with a presenter; D1 on Darwin. The Mac step M1 to M4 informs which of A or B is safe (102).

## D2 REGION block: unknown setting name, and lines overflow
| opt | what | files (lines) | result on the 56 probes (R01-R16 plus in2-92's 40) | open risks | src |
|---|---|---|---|---|---|
| name A leave | unknown name refuses badRegion (VTTParser :406) | none | G15, R01-R03, R06, R08 refuse | cue settings ignore an unknown name (:328, in2-89 H2), a REGION refuses: the two paths disagree | 97, 92 |
| name B skip unknown name | filter before the duplicate check (:388), mirrors :328 (hunk-NB.diff) | VTTParser.swift (1 to 3) | those 6 load; R04, R05, R16 still refuse; R07 and G24 still refuse, error line becomes the REGION line (3), not the setting line (4) | a test or message that names the line; placing the filter after the duplicate check would refuse a duplicated unknown name: not built | 97 |
| lines A leave | digits only then Int(), overflow refuses badRegion; lines:0 loads (in2-92 hunk) | none | G04, R10, R13 refuse; Int.max loads (R09) | none reported | 97 |
| lines B saturate | :395 Int(String(val)) ?? Int.max (hunk-OB.diff) | VTTParser.swift (1) | G04, R10, R13 load with l = 9223372036854775807 | a later renderer sizing a region from lines needs its own clamp: NOT_RUN | 97 |
| lines C named error | :395 refuse with new case regionLinesOverflow(line:) (hunk-OC.diff) | VTTParser.swift (1), plus one public VTTError case | G04, R10, R13 refuse with that name | adds a public enum case | 97 |
Composition NB+OB and NB+OC apply cleanly and are cmp-equal to the combined files; each reverses to the base (97). No row that loads in the base changes under any variant; contentID of those rows equal in all six variants; tests89 42 PASS on base, NB+OB, NB+OC (97). Same class not covered: a cue setting line: with 20 digits refuses badSetting (R14), Int.max loads (R15); no hunk (97). Spec 6.2 skips unknown names (92); spec lines 3790-4027 unread line by line (92, 97).

## D3 region references and definitions (no option built: findings only)
| case | today | spec reading in 92 | options | src |
| cue names an unknown region (M43) | defined in in2-89 as goreda's decision; default unchanged in the base | not measured here | none built | 89, 99 |
| region without an id (G22, G23) | refuses badRegion (:410) | the "must be present" sentence names the cue settings list (looks like a draft typo); the algorithm gives an empty id | none built, undecided | 92 |
| duplicate region id (G21) | refuses badRegion (:180) | algorithm replaces the earlier definition (6.1) | none built | 92 |
Viewer effect: none measured; a region setting changes no id today (97 (d)). Reporting options for a cue that names a region (E3c, D1, D2, C1) belong to D5 (in2-123), not here.

## D4 presenter hunk for an empty label (in2-93 proposed, not applied)
| item | what | src |
| hunk | hide the label when lines is empty (PRESENTER-PROPOSED.diff, a/ b/ MetalPresenter.swift); keys on lines.isEmpty only | 93, 98 |
| files | MetalPresenter.swift, archive copy (1461 lines) and gorav copy (662 lines): dry-run applies to both, archive no offset, gorav offset -36, 0 fuzz; forward and reverse cmp on a copy | 98, 93 |
| archive copy, if AppKit measures "" as one line (H1) | a one-line dark 65% strip where the cue shows; hunk removes it for lines [] | 98 |
| archive copy, if "" measures 0 (H0) | layout refuses both labels (subtitleLayoutRefused, set only, never read); an empty cue also blocks the other slot's text (C7, C8) and setSubtitlePosition returns false, the session says unsupportedCommand; hunk removes it for lines [] | 98 |
| gorav copy | no guard, no refusal: a 90 pt dark empty box by reading the code; hunk removes it for lines [] | 98 |
| not covered by the hunk | [""] (C2) and blank-only text ("   ", ASS "\N\N") still show a strip; no real parser makes C2 today; matches SRT blank text (refused at load) so a separate choice | 98 |
| alternative | D1 option B means the presenter never receives a no-line cue | 96, 98 |
Model heights (26 pt per line) are INVENTED, control flow only (98). Never run: AppKit, the presenter, the hunk built. Needs a Mac and the presenter package: M1 (cellSize of "", "\n", "\n\n", "   "), M2, M3, M4 (in2-102). Not built: the hunk on either copy.

## D6 refusal name for a non-srt format; D7 srt versus vtt priority (no option built)
| | today (EXECUTED, in2-99 probe99, stack 2) | places a change would touch | open risks | src |
| D6 | .path and .tag with a vtt candidate give unsupportedASS (P5, P6); .auto gives noExactSidecar (P4); the shell prints "subtitleSidecar:unsupportedASS" (GorAVEmbeddedSession.swift:334, read) | SubtitleSidecarPlan.swift :57, :70, :87, :98, :105, :127; SubtitleSidecarSession.swift :4, :68, :71, :77, :88-89, :116-117 | renaming changes a public enum; tests that pin the post-load gate need an owner look; what a user sees: NOT_RUN (M5) | 99, 102 |
| D7 | exact .ass refuses today, srt only is accepted; .vtt not discovered (AutoLoad.swift:11 lists ass, srt, ssa; P2, P3) | SubtitleAutoLoad.swift :11, :67; SubtitleSidecarSession.swift loadExactPrimary and select (:68-77) | order if both exist: srt first or vtt first, nothing measured | 99 |
Both block step 3 of the in2-99 order; step 5 (a dropped .vtt reaching the loader; OpenIntentClassification.swift:53 already routes it) must wait for them. Smallest change that loads a track: rows 1 and 2 of in2-99 (SubtitleTrack only); the sidecar path would still refuse (99). Never run: the shell, Darwin, cue-output sidecar fixture rows (kits dir absent, in2-95).
