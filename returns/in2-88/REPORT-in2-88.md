# in2-88 report: WebVTT setting, cue-text and parsing rules vs VTTParser (findings only, nothing applied)
Bridge last read 01:58 UTC Dec 9 (tip 3b3b41bb; re-pulled 02:11, unchanged). Linux, Swift 6.0.3, modes 6 and 5, outputs byte-identical. Parser = in2-85 src VTTParser.swift (stage 3). Darwin NOT_RUN.

## (a) Source and what I read
- URL: https://raw.githubusercontent.com/w3c/webvtt/main/index.bs (Editor's Draft source, 6317 lines, fetched Dec 9 2026 with curl; copy webvtt-index.bs in this archive, sha256 prefix c1b23eaa5907909c). The ED is the source of the CR page https://www.w3.org/TR/webvtt1/ (read in in2-85). I did not diff the two texts; rule wording below is the ED's.
- Read IN FULL (source lines): syntax 1458-1683 (file structure, line terminator, REGION/STYLE/cue/NOTE blocks, timings, timestamp, settings list, percentage); caption/subtitle cue text 1698-1890; cue settings 2027-2190; file parsing 2454-2819; cue timings and settings parsing 2949-3334.
- Read only in part: region settings 1890-1935 (the id setting; width, lines, anchors and scroll value rules NOT read). NOT read: region settings parsing, cue text parsing rules 3334-4027 (6.4), DOM construction, rendering and the rest.
- Section numbers are my count of the headings in the source (4.1 file structure, 4.2.2 cue text, 4.4 cue settings, 6.1 file parsing, 6.3 timings and settings parsing); the source has none. Each rule below is quoted from the text.
- Two layers. G = grammar (what a conforming file may contain, section 4). P = what the parsing algorithm (section 6) does with the file. A file can be non-conforming and still be parsed by P. "Spec-valid" in the count means G = S.

## (b) Reclassification (EXECUTED results from in2-85 files, parser unchanged)
| id | construct | G | rule (quoted) | P (section 6) | VTTParser |
| U01 | empty payload | S | 4.2.2 "zero or more WebVTT caption or subtitle cue components" | 6.1: block ends at the blank line, cue text is the empty buffer, cue is added | REFUSED missingText :197 |
| U02 | &amp; &lt; &nbsp; | S | 4.2.2 "An HTML character reference" is a component | text kept | LOADS verbatim (not decoded) |
| U03 | <00:01.500> inside cue | S | 4.2.2 "A WebVTT cue timestamp ... must be greater than ... the cue's start time offset, and less than the cue's end time offset" (1.5 is inside 1..2) | n/a (6.4 NOT read) | LOADS verbatim |
| U04 | <ruby>漢<rt>kan</rt></ruby> | S | 4.2.2 "A WebVTT cue ruby span consists of" | n/a | LOADS verbatim |
| U05 | leading/trailing spaces in text | S | 4.2.2 "cue text span consists of one or more characters other than LF, CR, &, <" | kept | LOADS verbatim |
| U06 | align:middle | N | 4.4 align value "start, center, end, left, right" (no middle) | 6.3 "align": no branch matches, ignored, cue kept | REFUSED badSetting |
| U07 | size:100 | N | 4.1 "WebVTT percentage ... A U+0025 PERCENT SIGN" | 6.3 size: "parse a percentage string ... fails, jump to next setting" | REFUSED badSetting |
| N01 | 1-digit hours | N | 4.1 "Two or more ASCII digits" | 6.3: a first field that is not exactly 2 digits means hours, so accepted | REFUSED badTimestamp (matches G, stricter than P) |
| N02 | start out of order | N | 4.1 "must be greater than or equal to the start time offsets of all previous cues" | no check | LOADS (matches P) |
| N03 | header lines after WEBVTT | N | 4.1 "Two or more WebVTT line terminators" after the signature line | 6.1 Header: "collect a WebVTT block with the in header flag set" (tolerated) | LOADS (matches P) |
| N04 | trailing spaces after timing | S (changed from N) | 4.1 cue block "one or more spaces or tabs followed by a WebVTT cue settings list" and the list is "zero or more" | tokens, none | LOADS |
| N05 | no blank line after WEBVTT | N | 4.1 same rule as N03 | 6.1: the line is read with the in header flag, which does not take an arrow line, so the position resets and the block loop then parses it as a cue (tolerated) | REFUSED badHeader (stricter than P) |
| N06 | no blank line between cues | N | 4.1 "cue payload ... must not contain the substring -->" | 6.1: a timing line at line count 3 ends the cue and starts the next block, both cues kept | REFUSED textContainsArrow (stricter than P) |
| N07 | end equals start | N | 4.1 "must be greater than the start time offset" | no check | REFUSED endNotAfterStart (stricter than P) |
| N08 | STYLE after a cue | N | 4.1 body order | 6.1 STYLE only when "seen cue is false"; otherwise the block is dropped | REFUSED misplacedBlock |
| N09 | size:150% | N | 4.1 "percentage must be in the range 0..100" | ignored | REFUSED badSetting |
Net: U01-U05 and N04 move to S (6 rows); U06, U07 are N (so in2-85 U06/U07 are not spec-valid refusals); N rows otherwise stay N.

## (c) Settings files (gen88.swift, 51 files in gen88-files/, results out/results88-swift{6,5}.txt, identical)
Three cues each, the setting on cue 1. LOADS = file accepted with the same 3 cues; setting values are not inspected after parsing.
| kind | S rows (all LOADS) | N rows (all REFUSED, line 3; M43 is S? and is in the region row) |
| vertical | M01 rl, M02 lr | M03 foo, M04 RL |
| line | M05 0, M06 5, M07 -1, M08 50%, M09 100%, M10 50.5%, M11-M13 ,start/,center/,end, M14 50%,end | M15 ,middle, M16 1.5, M17 150%, M18 -5%, M19 auto |
| position | M20-M22 0/50/100%, M23-M25 ,line-left/,center/,line-right | M26 50, M27 50%,left, M28 101%, M29 auto |
| size | M30 0%, M31 100%, M32 50.5% | M33 100, M34 101% |
| align | M35 start, M36 center, M37 end, M38 left, M39 right | M40 middle, M41 Left |
| region | M42 region:fred (defined) LOADS | M43 region:nosuch REFUSED unknownRegion line 3 (rule S?, see below) |
| lists | M44 all six, M45 tabs and spaces, M51 spaces only: LOADS; M46 foo:bar: REFUSED badSetting line 3 | M47 duplicate align REFUSED duplicateSetting; M48 "align:", M49 "foo", M50 ":bar" REFUSED badSetting |
Result: of 31 S rows, 30 LOAD and 1 REFUSES: M46 (unknown setting name), VTTParser.swift:329. Every N row is refused (19), at line 3, all in parseSettings (:327-360) or :364.
Notes: M46 is S because 4.1 says "A WebVTT cue setting name and a WebVTT cue setting value each consist of any sequence of one or more characters". 4.4 also says "The current available WebVTT cue settings that may appear ... are" six names; if a reader takes that as a closed list, M46 is N, but 6.3 still IGNORES an unknown name, it never fails the cue, so a refusal is stricter than both readings. M43: I found no rule requiring the region to exist; 6.3 sets the region to null. Marked S? (undecided), not counted.

## Recount, refused spec-valid (G = S) constructs, EXECUTED
- in2-85 files: C24, C25, C27 (STYLE/REGION then whitespace, :172, :177), C36 (unknown setting name, :329) plus U01 (empty payload, :197) = 5 of 54 S rows (48 + U01-U05 + N04). The in2-85 count of 4 was provisional and is now 5.
- gen88: M46 (same cause as C36). Files refused: 6; distinct causes: 3 (whitespace after STYLE/REGION; unknown setting name; empty payload). Open: M43 (unknown region reference), a 4th cause if goreda decides a missing region must load.
- Stricter than the parsing algorithm but for NON-conforming input (not counted): invalid setting values (M03-M04, M15-M19, M26-M29, M33-M34, M40-M41, M47-M50), 1-digit hours, no blank between cues, end equal to start. A real file with one bad setting value is refused whole where section 6 would keep the cue and ignore the setting.

## (d) Ranking (what is likely in a common file), evidence limits as in in2-85
1 Unknown setting name (C36, M46): settings are the one free-form field on the timing line, and the FFmpeg writer passes stream settings through unchanged (webvttenc.c, read in in2-85). 2 Empty payload (U01): an empty cue can come from a stream packet with no text; no exporter source read, likelihood unknown. 3 STYLE/REGION followed by whitespace (C24, C25, C27): needs trailing whitespace on a rare block. Not ranked: invalid setting values (non-conforming). No corpus of real files was run (NOT_RUN).

## (e) Proposed diffs, NOT applied (PROPOSED-NOT-APPLIED.diff against in2-85 src/VTTParser.swift; before/ and after/ whole files; forward and reverse patch cmp OK)
- :172, :177 accept trailing spaces or tabs after STYLE and REGION.
- :329 `else { continue }` for an unknown setting name. Note M50 ":bar" also starts loading, as 6.3 says. Policy choice for goreda; default unchanged.
- :197 remove the missingText guard, so an empty payload gives a cue with lines []. NOT_RUN: whether SubtitleController/schedule/presenters accept a cue with no lines; an alternative is to skip such a cue. goreda decides.
EXECUTED on a copy of the module, both Swift modes identical: gen85 (64 files): S 44 LOADS 4 REFUSED to 48 LOADS; U01 now LOADS (U group 5 LOADS 2 REFUSED); N group unchanged (3 LOADS, 6 REFUSED). gen88: M46 and M50 now LOAD (31 S LOAD; N: 1 LOADS, 18 REFUSED); M43 still refused. in2-81 VTT rows not rerun for this diff.

## Limits
Parts of the spec named above are unread (6.2, 6.4, region value rules, rendering). The ED text may differ from the CR at the TR URL. Group assignment is mine. Session code and SubtitleTrack.load routing are not covered (in2-76 F9: .vtt not routed). Files: gen88.swift, gen85.swift (in2-85 generator, whole), out/, gen88-files/, webvtt-index.bs, before/, after/, PROPOSED-NOT-APPLIED.diff, SHA256SUMS.
