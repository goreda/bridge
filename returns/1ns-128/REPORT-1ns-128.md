# 1ns-128 second reader: in2-92 (WebVTT 6.2 and 6.4 against VTTParser)
EXECUTED: hash checks, patch forward/reverse, line-by-line read of 6.4 (webvtt-index.bs 3790-4027), syntax reads of 4.3 and 6.2, log spot checks. NOT_RUN: Swift, probes, tests.

## (a) Verification
sha256sum -c: 0 non-OK. before/VTTParser.swift cmp == returns/in2-89/after/VTTParser.swift. FIXES-92.diff (one line, :395 n > 0 -> n >= 0): forward cmp == after/, reverse cmp == before/.

## (b) 6.4 lines 3790-4027, read line by line
Read in full: the start tag state (:3793-3831), start tag class state (:3833-3874), start tag annotation state (:3876-3924), HTML character reference in annotation state (:3926-3936), end tag state (:3938-3959), timestamp tag state (:3961-3978), and the loop tail (:3980-4027). The issuer's search result is confirmed: no step fails or refuses. Every path appends to result/buffer/classes, transitions state, or RETURNS a tag (start tag, end tag, timestamp tag). Each "abort these steps" follows a successful tag return at the end-of-file marker, so even an unclosed tag yields a tag at EOF; the ">" entries advance and return through the same EOF entry. Nothing is rejected anywhere in the tag scanner. VTTParser keeping cue text verbatim therefore misses nothing refusable: 6.4 never refuses by construction.

## (c) The two class V refusals against the syntax
Rule (4.3, WebVTT region lines setting, component 3, index.bs :1949-1952): the value is "One or more ASCII digits." No range, no minimum above zero, no digit-count cap.
- G02 lines:0: "0" is one ASCII digit, so the setting is syntactically valid; the n > 0 guard at :395 refuses valid input. Class V confirmed. 6.2 agrees: the lines branch (:2858-2867) only skips when the value "contains any characters other than ASCII digits", then "Interpret value as an integer" and set lines; 0 is accepted.
- G04 lines with 20 digits: "one or more" has no upper bound, so valid; the refusal is Int overflow in Int(String(val)) at :395, a parser limit, not a spec rule. Class V confirmed. The issuer's choice to leave G04 unpatched (saturate vs cap is policy) stands.

## (d) Region without an id: the sentences
index.bs :1921-1924: "A WebVTT region identifier setting must be present in each WebVTT cue settings list. Without an identifier, it is not possible to associate a WebVTT cue with a WebVTT region in the syntax." The sentence names the CUE settings list, but a cue settings list can only contain the 4.4 "region" setting, never the "id" setting, so as written it requires a setting that cannot appear there at all; that supports the issuer's draft-typo reading. Against the refusal: the region settings list grammar (:1894-1898) is "zero or more of the following components ... in any order", which permits omitting id; 6.1 initializes the region's identifier to the empty string (:2756-2758); 6.2's id branch (:2852-2854) only overwrites it if an id setting appears. Neither grammar nor algorithm refuses a region without an id. My addition: even if the sentence is NOT a typo and was meant for region settings lists, the algorithm still does not refuse, so G22/G23's refusal stays stricter than the algorithm under either reading. Issuer's "undecided, no patch" stands.

## (e) Five-row spot check, PROBE-TABLE.md vs out-swift6.txt
G02: table REFUSE badRegion; out REFUSE badRegion(line: 4). MATCH. G04: REFUSE badRegion(line: 4). MATCH. G15: REFUSE badRegion(line: 4). MATCH. G22: REFUSE badRegion(line: 3). MATCH. T11: REFUSE lineTooLong(line: 4, limit: 65536). MATCH. (Sixth: T12 LOAD, cues=1, 65536 scalars. MATCH.) Totals: 20 LOAD + 20 REFUSE rows; out-swift5 == out-swift6. G12 LOAD shows regions=1{id=r1 w=40.0} cueRegion=["r1"], so a cue really binds the region. With the hunk (out-hunk-swift6): only G02 flips REFUSE -> LOAD (l=0), both modes identical; tests89 42 PASS 0 FAIL before and after, both modes.

## (f) What the report does not say
1. The scanner detail behind T02: unclosed tags still produce a tag at EOF (every state's end-of-file entry returns), so "loads" is not just VTTParser leniency; the spec's own scanner would also produce DOM nodes for them.
2. The draft's own uncertainty: an HTML comment inside the end-tag state (:3942) asks "should we ignore anything after spaces, tabs, and line feeds?"; as written, "</v foo>" is one tag named "v foo" (matches nothing), not an error. Cosmetic.
3. 6.2's id branch performs no validation at all ("Let region's identifier be value"), so G27 (id containing -->) is refused by the parser but only skipped-tolerated by the algorithm; the issuer classes it I via the 4.3 syntax ban, consistent.
4. G22 refuses at line 3 (missing id, :410) while G14-G21 refuse at line 4 (bad setting); visible in the logs, consistent with the code paths.
5. Nothing contradicts the issuer.

Swift NOT_RUN throughout; verification by patch+cmp, spec reads and log reads. Second reader: 1ns-128. Max 90 lines.
