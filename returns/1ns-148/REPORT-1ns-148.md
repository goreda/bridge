# 1ns-148 second reader: in2-111 untested refusal probes. Lab: 1ns.
Bridge main 1079bc9a. Public files only, no patch. EXECUTED on this box (Linux): sha, source reads of in2-94/stack2, log reads. Swift NOT_RUN here.

## (a) sha256sum -c on returns/in2-111
EXECUTED: 3 of 3 OK (REPORT, p111.swift, run-p111.txt).

## (b) Throw site for each row (source reads, EXECUTED)
- ASS missingEventsFormat: three throw sites, exactly as note 1 says. ASSParser.swift:134 (Format lacks start/end/text: rows ass-a, ass-b), :140 (Text not last: row ass-c), :142 (Text named twice: row ass-d). The printed line numbers (6 for the Format rows, 7 for the Dialogue rows) match note 2.
- SRT missingBlockSeparator: one site, SRTParser.swift:66, inside the text loop: a positive-integer line whose NEXT line contains "-->" refuses, valid or not. Rows srt-a and srt-b (line: 4) match; srt-b's invalid timing still trips it because only contains("-->") is tested.
- noSidecars: two guards, SubtitleSidecarPlan.swift:82 (select) and :122 (selectPreferred). The 3 rows match.
- requestedTagAbsent: :103, returns the caller's tag unchanged (t, not lowercased). Both rows match, including note 4 (tag("EN") over [en,tr] succeeds; matching is case-insensitive at :101, the success row m.en.srt).
- duplicateTag: checked before any selector at :84 (select) and :123 (selectPreferred); helper at :136-143 compares lowercased but returns the later candidate's original casing. All 4 rows match, including the duplicateTag(EN) casing row and the .tag(tr) row that refuses although tr is present.

## (c) srt-c no-throw note
EXECUTED: consistent with the code. The :66 guard needs lines[i+1].contains("-->"); srt-c has no timing line, so "2" and "world" fall through into textLines of cue 1 (the loop at :62-69 appends them). No throw, cues=1 as printed.

## (d) duplicateTag-before-selector claim
EXECUTED: holds at :84 and :123, before the .auto/.tag/.path branching at :86-107 and before the preference loop at :124-131. Note 3 verified. Note 6 also verified: selectPreferred([de],[en]) exhausts preferences and falls to select(.auto) (:131), which returns noExactSidecar (:93).

## (e) What the report does not say
1. COUNT DEFECT: the header says "19 ROW lines" but run-p111.txt has 20 ROW lines (grep -c: 20). Every printed row is consistent with the code; the count in the prose is off by one.
2. Throw-site line numbers (:134/:140/:142, :66, :82/:122, :103, :84/:123) appear nowhere in the report; a checker has to find them.
3. The Format guard at :134 has three failing sub-cases (missing Start, missing End, missing Text); rows exercise Start and Text but not End. Same site, so coverage stands, but the gap is unstated.
4. The .path selector (notDiscovered at :96) gets no row; in2-108 listed it as test-covered by name, so it is out of scope, but the report does not say so.
5. "19 rows" also hides that 5 of the 20 are control rows (ass-ok, srt-c, srt-ok, tag(EN), selectPreferred(de)); the throw-row count is 15.

## Result
Every row's printed outcome matches the source at its throw site; notes 1-6 all verify. One prose defect: the 19 vs 20 row count. NOT_RUN: Swift compile, Darwin, any product tree.
