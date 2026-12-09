# 1ns-133 second reader: in2-97 (REGION unknown name, lines overflow)
EXECUTED: hash checks, patch/cmp forward and reverse on the stack-2 VTTParser.swift, line reads of each variant, probe and tests89 output reads, contentID compares across variants. NOT_RUN: Swift, builds, probes, tests.

## (a) Hunks forward and reverse
sha256sum -c: 0 non-OK. Base = returns/in2-94/stack2/VTTParser.swift. hunk-NB, hunk-OB, hunk-OC each: forward on the base cmp-equal to after/NB, after/OB, after/OC; reverse cmp-equal to the base. NB then OB cmp-equal after/NBOB; NB then OC cmp-equal after/NBOC. All CONFIRMED.

## (b) Lines 388 and 395 after each hunk
EXECUTED by reading each variant. Base: line 388 is the duplicate check `guard seen.insert(key).inserted else { throw VTTError.badRegion(line: ln) }`; line 395 is `guard allDigits(val), let n = Int(String(val)), n >= 0 else ...` (the in2-92 lines:0 form). After NB: line 388 is the new filter `guard ["id","width","lines","regionanchor","viewportanchor","scroll"].contains(key) else { continue }`, and the duplicate check moves to 389. The filter sits BEFORE the duplicate check, as the report says (mirroring line 328 for cue settings). The six names in the filter are exactly the six cases the parseRegion switch handles (id, width, lines, regionanchor, viewportanchor, scroll; default refuses): no handled name is skipped, no extra name listed. After OB: line 395 is `guard allDigits(val) else ...` and 396 `r.lines = Int(String(val)) ?? Int.max` (saturate). After OC: the new enum case at :49 shifts the loop by one line, so `case "lines":` is at 395, the allDigits guard at 396 and the regionLinesOverflow refuse at 397 (the report's "line 395" is base numbering). NBOB: filter at 388, duplicate at 389, saturate at 396-397. NBOC: filter at 389, duplicate at 390, overflow refuse at 397-398 (both insertions shift). CONFIRMED.

## (c) Four probe rows vs swift6 outputs (one per option)
Base (probe-A-swift6): G15 R01 R02 R03 R06 R08 REFUSE badRegion(line: 4); G24 R07 REFUSE badRegion(line: 4). Matches the "leave" column.
NB: G15 R01 R02 R03 R06 R08 LOAD (cid c42fac170e6ceda0); R04 (empty value), R05 (no colon), R16 (duplicate known width) still REFUSE badRegion(line: 4); G24 and R07 still REFUSE but at line 3 (the REGION line, "no id" end-of-parseRegion throw). Matches the report.
OB: G04 R10 LOAD with l=9223372036854775807; R13 still REFUSE badRegion(line: 4) under OB alone. Matches.
OC: G04 R10 R13 REFUSE regionLinesOverflow(line: 4). Matches. NBOB loads R13 (l=Int.max), NBOC refuses regionLinesOverflow, as the report's composition note says. All swift5 files cmp-equal their swift6 counterparts; tests89 SUMMARY is H1 12 H2 6 H3 6 K 18, 0 fail, on A, NBOB, NBOC (both modes).

## (d) No loading file changes contentID
EXECUTED. All 25 rows that LOAD in probe-A keep a byte-identical cid in every variant (0 mismatches across NB, OB, OC, NBOB, NBOC). Distinct cids each appear exactly 6 times (once per variant); c42fac170e6ceda0 appears 113 times, which decomposes as 15 base-loading single-cue rows x 6 variants + 6 rows loading only in the three NB variants + 2 rows loading only in OB and NBOB + R13 in NBOB only. Code side: SubtitlePlanContentID.compute (SubtitlePlan.swift:134) takes cues, styles, playRes, unsupportedOverrides, skippedStyles; there is no region or cue-setting input, and R08 (cue region r1, width 50, lines 3, scroll up) has the same cid as the same cue with no region. CONFIRMED: no loading file changes contentID, and a region edit alone cannot issue a new revision.

## (e) What the report does not say
1. R13 is a COMBINED fixture: its REGION line is `id:r1 lines:99999999999999999999 colour:red`, both a 20-digit overflow and an unknown name. That is why it refuses badRegion under A, NB alone and OB alone, loads only under NBOB, and refuses regionLinesOverflow under NBOC. The report lists R13 only as an overflow row and never says it also carries an unknown name; the cross-variant table is consistent, but the fixture's double nature is unstated.
2. Under OC the refuse line is 397, not 395 (enum case insertion shifts the loop). The report's "line 395" is base numbering.
3. R16's fixture also carries an unknown name (colour:red) next to the duplicate width; under NB the duplicate check still fires first among the remaining known keys, which is why it stays refused. Consistent, unstated.
4. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch, cmp and output reads. Second reader: 1ns-133. Max 90 lines.
