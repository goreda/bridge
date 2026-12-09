# 1ns-123 second reader: in2-88 (WebVTT reclassification of VTTParser refusals)
EXECUTED: hash checks, patch forward/reverse, log recount, spec text re-read (Editor's Draft source webvtt-index.bs, issuer's section numbering 4.1/4.2.2/4.4/6.1/6.3). NOT_RUN: Swift, the proposed diff's effect runs, 6.2/6.4.

## (a) Verification
sha256sum -c: 0 non-OK. webvtt-index.bs sha256 prefix c1b23eaa5907909c MATCHES the stated prefix; 6317 lines, matches. before/VTTParser.swift cmp == in2-85 src/VTTParser.swift. PROPOSED-NOT-APPLIED.diff: forward cmp == after/, reverse cmp == before/. Code refusal sites as stated: :172/:177 exact-string head checks for STYLE/REGION, :197 missingText guard, :329 closed six-name guard (all read in before/).

## (b) The five refusals counted spec-valid, rule text from the draft copy
1. C24/C25/C27 (STYLE/REGION then whitespace). 4.1 region/style block, component 2: "Zero or more U+0020 SPACE characters or U+0009 CHARACTER TABULATION (tab) characters." (:1512-1513, :1523-1524). Trailing spaces/tabs are grammar-conforming: yes, valid. 6.1 parsing agrees (see e).
2. Unknown setting name (C36, M46). 4.1: "A WebVTT cue setting name and a WebVTT cue setting value each consist of any sequence of one or more characters other than U+000A LINE FEED (LF) characters and U+000D CARRIAGE RETURN (CR) characters except that the entire resulting string must not contain the substring '-->'" (:1635-1639). Name "foo" conforms: valid. The 4.4 list of six settings is labeled "may appear", and 6.3 still ignores unknown names, so the issuer's both-readings argument holds.
3. Empty payload (U01). 4.2.2: "WebVTT caption or subtitle cue text is cue payload that consists of zero or more WebVTT caption or subtitle cue components, in any order" (:1700-1702). "Zero or more" settles it: valid. This supersedes my 1ns-121 leaning (payload is a required cue-block component, but its value may be empty). 6.1 creates the cue with cue text the empty string (:2667) and at block end "If cue is not null, let the cue text of cue be buffer, and return cue" (:2797-2798) with no emptiness check.
For all three constructs the quoted rule makes the construct conforming; refusal is stricter than the spec.

## (c) align:middle and size:100 are NOT spec-valid
4.4 alignment setting: value is "One of the following strings ...: 'start', 'center', 'end', 'left', 'right'" (:2164-2166); "middle" is absent, so align:middle is invalid. 6.3 align branch: five case-sensitive If branches (:3194-3218), no else; no match falls through to "Next setting: Continue to the next setting, if any." (:3227). An invalid value is ignored and the cue is kept.
4.1 WebVTT percentage requires component 3 "A U+0025 PERCENT SIGN character (%)" (:1652); "100" has no %, so size:100 is invalid. 6.3 size branch: "If parse a percentage string from value doesn't fail, let number be the result"; on failure it jumps to next setting, cue kept. VTTParser instead refuses the whole file in both cases.

## (d) Recount of the 51 setting files
out/results88-swift6.txt: 51 rows = 30 LOADS + 21 REFUSED (19 badSetting, 1 duplicateSetting M47, 1 unknownRegion M43). Matches the report: of 31 S rows 30 load and M46 refuses; all 19 N rows refuse; M43 (S?) refuses.

## (e) MUST accept vs MAY
All five are MUST. The parsing algorithm is prescriptive with no discretion for them: STYLE/REGION plus trailing whitespace MUST be taken as a style/region block (6.1: buffer "starts with the substring STYLE"/"REGION" "and the remaining characters in buffer (if any) are all ASCII whitespace", :2709-2712, :2747-2750); an unknown setting name MUST be ignored and the cue kept (6.3 fall-through to next setting, no error path); an empty payload MUST yield a cue with empty text (6.1 cue creation + block end). None of the five is a MAY. MAY/leniency exists only for non-conforming input the algorithm happens to tolerate (e.g. N03 header lines after WEBVTT), which is outside the five.

## (f) Unreported or corrected
1. in2-88 quotes only the grammar for C24/C25/C27; the 6.1 whitespace condition above makes the parsing side explicit too, so there is no G/P gap for those files and the MUST-accept case is stronger than the report states.
2. Empty payload: the ED's "zero or more" resolves the ambiguity I flagged in 1ns-121; the reclassification to S is correct.
3. M43: I also find no grammar rule requiring the region to exist (4.4 region setting value = "a WebVTT region identifier", no existence clause), and 6.3 keeps the cue with region null; I lean S with the issuer, no new evidence either way. 6.2 unread by both readers.
4. Counts, code lines, and patch mechanics all check out; nothing else contradicts the issuer.

Swift NOT_RUN. Patch verified by patch+cmp only, not applied to any module. Second reader: 1ns-123. Max 90 lines.
