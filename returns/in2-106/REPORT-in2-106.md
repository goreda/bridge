# in2-106: options table, region references (D3 of in2-99). Lab: in2. No pick.
Bridge last read 2026-12-09 05:38 UTC (tip 3721d2bb). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux, -Onone, Swift 6 mode only (Swift 5 not rerun). Darwin NOT_RUN. No product file touched; every hunk is a proposal.
Base = returns/in2-94/stack2/VTTParser.swift (orig/). Section numbers are the in2-88 count (6.1 file parsing, 6.2 region settings, 6.3 cue timings and settings); spec text = returns/in2-88/webvtt-index.bs, lines cited.
Probes: prog/main.swift (parseDocument, then contentID of doc.cues, the call cid89 uses) over 14 case files (cases/), the 64 gen85 files, 51 gen88 files (in2-88), 40 in2-92 probe files. 9 builds, outputs logs/out.<variant>.<set>.txt.

## (a) and (b): what the parser does today, what the spec does
| case | parser today (EXECUTED, base) | spec (rule, quote) |
| 1 cue names an undefined region (A1, A2) | REFUSE unknownRegion (:363) | 6.3 "region" (idx 3032): "Let cue's WebVTT cue region be the last WebVTT region in regions whose identifier is value, if any, or null otherwise." The cue stays, region null. |
| 2 region block without an id (B1, B2 "REGION" alone) | REFUSE badRegion (:410) | 6.1 region creation (idx 2756): "Let region's identifier be the empty string." Settings are then collected (6.2, 2852 "id" sets it); the block is added to regions (2554). Nothing refuses. |
| 3 duplicate region id (C1, C2) | REFUSE badRegion (:180) | 6.1 (2554): "if block is a WebVTT region object, add block to regions". Both kept; 6.3 picks "the last" with that id. (in2-92 finding 4 says "replace"; the text says add, last wins.) |
| 4 region block after a cue (D1, D2, D3) | REFUSE misplacedBlock (:178) | 6.1 (idx 2746): REGION is recognised only "If seen cue is false". After a cue the block is not a region; with no "-->" it yields no cue and is ignored; with a "-->" line it is a cue whose identifier is "REGION". A cue that named the region earlier or later gets null (case 1). |
Also today: STYLE after a cue refuses the same way (D4); same spec rule (seen cue false). Not in this card, no hunk made.

## (c) Options, one hunk each (hunks/<name>.diff, base = stack 2 VTTParser, -p1; fwd, rev cmp and apply on in2-105's final file all EXECUTED, 9 of 9)
| case | option | hunk | result on my cases (EXECUTED) |
| 1 | leave | none | refuse, as today |
| 1 | A1 follow 6.3: region null, cue kept | A1 (2 lines) | A1 loads, region [nil]; A2-file: other region still resolves |
| 1 | A2 other: keep the unresolved name | A2 (3 lines) | loads, cueRegion ["nope"], regions []. A consumer must handle a name with no region |
| 2 | leave | none | refuse |
| 2 | B1 follow spec: empty id kept | B1 (2 lines) | loads, regions [""]; no cue can name "" (empty setting value refuses badSetting, :326). Two id-less regions then hit case 3 |
| 2 | B2 other: accept, do not record | B2 (3 lines) | loads, regions []; B3 (two id-less) loads |
| 3 | leave | none | refuse |
| 3 | C1 follow spec: keep both, last wins | C1 (1 line, a deleted guard) | both in doc.regions in file order; the parser's id set is idempotent. Choosing "the last" is the consumer's job: nothing reads Document.regions today (in2-92) |
| 3 | C2 other: keep the first, drop later | C2 (2 lines) | regions ["r1":w40]; a different later definition is lost silently |
| 4 | leave | none | refuse |
| 4 | D2 follow spec: after a cue, no-arrow block ignored, arrow block is a cue | D2 (4 lines) | D1 loads, no region; D2-file loads 2 cues (cue id "REGION"); a ref to it still refuses unknownRegion (D3-file) unless A1 is also taken |
| 4 | D3 other: accept a late REGION as a region | D3 (1 line deleted) | D1 loads with region r1; D3-file loads with ref r1; D2-file refuses badRegion (arrow line read as setting) |
| all four, spec | ALLSPEC = A1+B1+C1+D2 | ALLSPEC.diff | all 13 case files that refuse today load except D4 (STYLE, untouched); cid per file in logs/out.ALLSPEC._cases.txt |
Interactions: A3-file (cue before its REGION block) stays refused under A1 or A2 alone (REGION after a cue, case 4) and loads under A1+D2. B1 alone still refuses two id-less regions. A single hunk never changes a file that loads today.

## (d) What changes in contentID and the plan (EXECUTED: probes; plan NOT_RUN)
- Files that load today: every file of the three corpora (64 + 51 + 40 = 155) and the 14 cases that loads under base. In all 9 builds no LOAD line changed, so n and contentID are identical (grep of each out file against base).
- Files that newly load: each hunk changes only files that refuse today: A1/A2 two files (gen88 M43, in2-92 G28); B1/B2 G22, G23; C1/C2 G21; D2/D3 G29; ALLSPEC all of those. contentID covers the cue list only, so it does not change with region or cue-setting text: the cue lines of the case files give equal ids whatever the region lines are (3c06d188688acc2b for A1, A2, B1, D1, E1, R00 under ALLSPEC; 670b3b275ce128b7 for B2, B3, C1, C2).
- Plan: SubtitleTrack.load does not route .vtt (in2-76 F9; in2-99), so no plan is built from a VTT file today; plan effect is NOT_RUN (needs the wiring).
- Under every option the region data stays in Document.regions and Document.cueInfo; nothing in the module reads it (in2-92); presenter use NOT_RUN.

## Not run, limits
Darwin; Swift 5 mode; plan with a vtt Track; the fixture packs (in2-100). Bridge text of the in2-88 spec is a draft (index.bs ED), not a versioned release. Option names A1..D3 are mine. Hunk wording of comments inside the proposals is mine. No pick: goreda decides.
