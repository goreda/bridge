# in2-97 options table: REGION unknown name and lines overflow. Lab: in2.
Bridge last read 2026-12-09 04:07 UTC (tip adc2dd47). Standing queue approval, bridge only, no chat message, no repo writes. No pick: goreda decides.
Base module = in2-94 stack 2 (LATEST 13 files + stacked patches, includes the in2-92 lines:0 hunk, line 395 `n >= 0`). Swift 6.0.3 Linux, Swift 6 and 5: every probe output identical in both. Darwin NOT_RUN.
Probes: 56 files (the 40 of in2-92 plus R01-R16, probes/, INVENTED fixtures), program probe97.swift prints LOAD (cues, text, times, regions, cue region/line, contentID) or REFUSE (error).

## (a) What VTTParser does today (VTTParser.swift in stack 2, EXECUTED)
- REGION block, unknown setting name (line 406 `default`): refuses badRegion. G15 colour:red, G24 upper-case "ID:r1", R01-R03, R06, R08.
- Cue settings, unknown name (line 328, in2-89 H2): skipped, load. The two paths disagree.
- Order in the REGION loop: no colon or empty value (386), duplicate key (388), then the name switch. A duplicate unknown name refuses on the duplicate check (R03).
- lines in a REGION: ASCII digits only, then Int(). `lines:0` loads (R12, l=0). Int.max 9223372036854775807 loads (R09). Int.max+1 and 20 digits refuse badRegion (R10, G04, R13). 20 digits with leading zeros that fit Int load (R11, l=9).
- Same class outside this card, observed: a cue setting `line:` with 20 digits refuses badSetting (R14); Int.max loads (R15). No hunk for it.
- Nothing in the module reads Region.lines. No path from a .vtt file to a plan exists in the loader today (VTTParser is used only by EmbeddedCuePacket, which wraps a cue body with no REGION block).

## (b) Options (own hunks, hunk-NB/OB/OC.diff, 1 to 3 changed lines each)
| id | change | result on the probes |
|---|---|---|
| name A | leave | G15, R01-R03, R06, R08 refuse |
| name B | line 388: skip a setting name not in {id,width,lines,regionanchor,viewportanchor,scroll} before the duplicate check; mirrors line 328 | those 6 rows load; R04 (empty value), R05 (no colon), R16 (duplicate known width) still refuse; R07 and G24 (unknown name, no id) still refuse but the error line is the REGION line (3) not the setting line (4) |
| lines A | leave | G04, R10, R13 refuse badRegion |
| lines B | line 395: `Int(String(val)) ?? Int.max`, saturate | G04, R10, R13 load with l=9223372036854775807 |
| lines C | line 395 refuse with new case `regionLinesOverflow(line:)` (adds one public enum case to VTTError) | G04, R10, R13 refuse with that name. Nothing else changes |
Composition: hunk NB then hunk OB, and NB then OC, apply cleanly and are cmp-equal to the combined files built (after/NBOB, after/NBOC). Each hunk reverses to the base, cmp equal (EXECUTED).

## (c) Probe results (out/probe-*-swift6.txt and swift5.txt, 6 variants, 56 rows each)
Rows that differ from the base, per variant:
- NB: G15 R01 R02 R03 R06 R08 REFUSE to LOAD; G24 R07 error line 4 to 3.
- OB: G04 R10 REFUSE to LOAD.
- OC: G04 R10 R13 error name badRegion to regionLinesOverflow.
- NB+OB (after/NBOB), NB+OC (after/NBOC): the union of the above, no other row changes (R13: loads under name B + lines B, refuses regionLinesOverflow under name B + lines C).
No row that loads in the base changes in any variant. in2-89 tests89: 42 PASS 0 FAIL on base, NB+OB, NB+OC, both modes (out/tests89-*).

## (d) contentID and the plan for files that load today
- contentID hashes cues (count, times, text, style data, PlayRes), not regions or cue settings (SubtitlePlan.swift compute). EXECUTED: the contentID printed for every row that loads in the base is identical in all six variants. So no loading file changes contentID or plan.
- Rows that load only under an option (NB: unknown region name; OB: overflow) give the same contentID as the same cue text without the region (c42fac170e6ceda0 on all single-cue probes, all variants). A region setting cannot change the identity, so a region edit alone does not issue a new revision. That holds today for any region, not only these.
- Under lines B a region carries lines = Int.max; nothing reads it today. A later renderer that sizes a region from lines would need its own clamp (NOT_RUN: no renderer, no Mac).

## Judgment calls and limits
- Name B placed the filter before the duplicate check, as line 328 does for cue settings. Putting it after would refuse a duplicated unknown name; that is a different choice, not built.
- The REGION error line for "no id" is the same refusal but a different line number under B. Flagged because a test or message may name the line.
- Spec side (WebVTT 6.2) is as read in in2-92: the algorithm skips unknown names and does not refuse; the spec copy lines 3790-4027 remain unread line by line (in2-92 limit, not needed here).
- Fixtures are invented. NOT_RUN: Darwin, any renderer, the kits/vtt-fixtures and kits cue fixtures (absent from the bridge).
