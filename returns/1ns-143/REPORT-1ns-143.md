# 1ns-143 second reader: in2-106 region options. Lab: 1ns.
Bridge main 20d9bbb7. Public files only. No patch to any product file. EXECUTED on this box (Linux): sha, patch+cmp, spec line reads, log reads. Swift NOT_RUN here.

## (a) sha256sum -c on returns/in2-106
EXECUTED: 75 of 75 OK, zero failures.

## (b) Nine hunks forward and reverse on the base parser
EXECUTED: base = returns/in2-94/stack2/VTTParser.swift, patch -f -p1, cmp against var/VTTParser.<name>.swift forward and back to base reverse.
A1, A2, B1, B2, C1, C2, D2, D3, ALLSPEC: 9 fwd cmp equal, 9 rev cmp equal (18 of 18).

## (c) Five spec line citations vs returns/in2-88/webvtt-index.bs
EXECUTED, all five verify verbatim:
- 3032 (6.3 region setting): "the last WebVTT region in regions whose identifier is value, if any, or null otherwise." Exact.
- 2756 (6.1 region creation): "Let region's identifier be the empty string." Exact.
- 2852 (6.2 id): "Let region's identifier be value." Exact.
- 2554 (6.1): "Otherwise, if block is a WebVTT region object, add block to regions." Exact.
- 2746 (6.1): "Otherwise, if seen cue is false and buffer starts with the substring REGION ... then run these substeps." Exact.

## (d) ALLSPEC vs the four hunks in sequence
EXECUTED: applied A1, B1, C1, D2 in that order to the base parser. diff against var/VTTParser.ALLSPEC.swift: exactly one line differs, line 409, and only by the trailing comment "// spec 6.1: no id line gives the empty identifier", which the sequence carries (from B1.diff) and the ALLSPEC file lacks. Code identical. Confirms the claim.

## Spot checks on the logs (EXECUTED, log reads)
- out.base._cases.txt: 12 refuse with the expected error names and lines; E1 and R00 load. Matches the report's table.
- A1 vs ALLSPEC on corp_g85: LOAD lines identical (grep diff empty), consistent with "no LOAD line changed on files that load today". out.base.* logs are shipped, so the baseline exists in the packet.
- B1 on _cases: B1-file and B2-file load with regions [""], B3 still refuses badRegion(line: 6), matching "two id-less regions hit case 3".
- contentID values 3c06d188688acc2b and 670b3b275ce128b7 appear in out.ALLSPEC._cases.txt as claimed.

## (e) What the report does not say
1. The interaction claim "A3 loads under A1+D2" has no A1+D2 build or log in the packet; it is inferred from ALLSPEC (A1+B1+C1+D2), where A3 does load. A prediction, not a measurement.
2. The spec copy is cited by path only; its identity is not re-pinned (1ns-128 recorded sha prefix c1b23eaa5907909c for this file). The copy at 20d9bbb7 is the one cited.
3. Swift 5 mode and Darwin are NOT_RUN by in2-106 (says so); results are Swift 6.0.3 Linux -Onone only.
4. No hunk for STYLE-after-cue (D4): deliberately out of scope, stated, but the options table is region-only and a reader could miss that D4 stays refused under ALLSPEC.
5. Region setting values (e.g. lines:0 from in2-92) are not re-probed under any option; only ids and block acceptance are covered.
6. "Nothing reads Document.regions today" is cited from in2-92, not re-verified in this packet.

## Result
Every checkable claim verifies: shas, 18 patch applications, 5 spec citations, the ALLSPEC/sequence single-comment diff, and the sampled logs. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
