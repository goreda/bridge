# in2-66 defect hunt: SRTParser, ASSParser, EmbeddedCueDecoder (in2-65). Lab: in2.
LAB-BOARD last read: 2026-12-08 17:20 UTC (bridge tip b8be5610). Product files not changed. All probes EXECUTED on Linux swiftc 6.0.3 (Swift 6 and 5, outputs identical apart from timings). macOS NOT_RUN.
Inputs: the nine GorAVSubtitles snapshot files of in2-57 INPUT-SHA256S.txt (hashes verified 9 of 9) plus SubtitleCueDelivery.swift (tenth file, only for the consumer probe C01 to C03, sha256 in TENTH-INPUT-SHA256.txt), and returns/in2-65/EmbeddedCuePacket.swift (byte-equal to the bridge copy). 123 probes in probes-main.swift, output probe-output-swift6.txt (IDs below are the first column of that file).

## 1. Real defects (reproduced)
No crash and no hang was found in the three parsers. The in2-63 trap (F5) is gone in in2-65. Findings, worst first:

| # | Shape | Input | Expected | Observed | Where | Executed |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | `\h` (hard space) at the edge of ASS text | Text `\h\hHi`; Text `Hi\h`; Text `\h`; Text `{\an8}\h` | indent kept: NBSP NBSP Hi; `\h` alone is a valid blank-looking cue | `\h\hHi` gives "Hi" (indent lost, no error); `Hi\h` gives "Hi"; `\h` alone is refused (missingText); `{\an8}\h` refused (overrideOnlyText). In a packet, `\h` alone gives [] (D09). | ASSParser.swift:277 `out.trimmingCharacters(in: .whitespaces)`: CharacterSet.whitespaces contains U+00A0, so the NBSP made by `\h` (line ~263) is trimmed right after | yes: A13 A14 A15 A16 D09 |
| R2 | ASS Format with Text not last | `Format: Layer, Start, End, Text, Style` and row `Dialogue: 0,0:00:01.00,0:00:02.00,Hello, world,Default` | refuse, or text "Hello, world" | cue text "Hello" (cut at the comma), styleName "world,Default"; no error | ASSParser.swift:194 split with maxSplits = fields-1 gives Text only one field; Format check at :128 only requires that start, end, text appear. The in2-65 decoder already refuses this shape (its own guard); the parser does not | yes: A10 |
| R3 | Same cue identity for every embedded packet | two packets of one track (ass, srt, webvtt), same trackContentID | identity differs per cue (SubtitleController.swift:11 says identity is "(trackContentID, cue.index)" and the consumer clears only a cue with the same identity) | every cue gets cueIndex 1 (the synthetic one-cue document always yields index 1), so A and B have identity (7,1). With SubtitleCueConsumer: appear A, appear B, then disappear A clears B (consumer shows nil). | EmbeddedCuePacket.swift:43 and :46 (`cue.index` from the synthetic document, never a per-stream counter) | yes: D04 D05 D06, C01 C02 C03. Depends on how the not-yet-written wiring emits `disappeared`; the decoder itself only emits `appeared`. The wiring is NOT_RUN. |
| R4 | pts + duration overflows | pts 1e308, duration 1e308 | [] or a finite end | cue with end = +infinity | EmbeddedCuePacket.swift:39 checks pts and duration finite, not the sum; :43 adds them | yes: D01 |
| R5 | ASS Style fontsize | `Fontsize` = nan, inf, -5, 0x10 | refuse as "bad fontsize" | accepted: nan, inf, -5.0, 16.0 (Swift `Double(String)` takes nan, inf and C hex floats); no skippedStyles record | ASSParser.swift:173 | yes: A04 A05 A06 A07 |
| R6 | ASS PlayResX/PlayResY not an integer | `PlayResX: 1920.0` | 1920, or an explicit skip record | playResX is nil without any record (layout then uses the declared default 384x288; the presenter receipt covers the default, not the reason) | ASSParser.swift:114 `Int(v)` | yes: A33 |
| R7 | SRT block without the blank separator | `1`, timing, `A`, `2`, timing, `B` (no blank line before `2`) | two cues, or a refusal | one cue whose text is ["A", "2", "00:00:03,000 --> 00:00:04,000", "B"]; no error. This is the documented rule (blocks split on blank lines), but the result is wrong text on screen with no signal | SRTParser.swift:52 text loop | yes: S20 |
| R8 | SubtitleSchedule cost | 1 MB SRT of minimal cues (25,926 cues, parse takes 0.66 s) | linear | schedule build is quadratic: 2000 cues 0.20 s, 4000 0.81 s, 8000 3.24 s, 16000 13.0 s; the 25,926-cue file takes 33.6 s in an unoptimised build and 0.33 s with -O (16000 cues 0.12 s). Not a hang at 1 MB with -O; the growth is 4x per doubling. | SubtitleSchedule.swift:29 compares every cue with every earlier cue | yes: probe2-output-swift6-unoptimized.txt, probe2-output-swift6-O.txt. Not a parser; it consumes parser output. The "non-overlapping" label in the output lines is loose (floating drift makes a few overlaps, "issues=" shows them); it does not change the timing. |

Fixes: R1, R2 and R4 have a one-line diff each in PROPOSED-FIXES.diff (NOT applied; no product file touched). EXECUTED on a variant build: the 144 in2-65 tests give ALL PASS in Swift 6 and 5 with the diff applied (fix-variant-tests-swift6.txt, fix-variant-tests-swift5.txt), and the probe rows change only as listed in section 3. My first draft of R2 put the check on the Format line; it broke two pinned in2-63 tests (e4, e6: an earlier Format with Text off the end, then a standard one), so the check sits on the Dialogue row instead. R3, R5, R6, R7 and R8 are behaviour or design choices for goreda; no diff offered. Judgment calls inside the R1 diff: it trims only space and tab, so U+3000 and other Unicode spaces at the edge of the text are now kept (before they were trimmed); R1 `\h` alone becomes a one-NBSP cue instead of a refusal.

## 2. Candidates not reproduced or not a defect
- Docstring says override blocks are "non-nested" (ASSParser.swift:232) but the code nests: `{a{\b1}c}d` gives "d" (A20). Whether libass shows "c}d" was NOT checked (no libass run here), so not listed as a defect.
- WebVTT packet text containing " --> " gives [] (D20) while SRT gives a cue (D17). I believe WebVTT forbids "-->" in cue text, but I did not re-read the spec in this run; treat D20 as probably correct, unverified.
- Overflow trap on huge hours: not reproduced. SubtitlePlanContentID.feedMs already takes the non-finite or huge path (SubtitlePlan.swift:152). A27 and S14 (hours = Int.max) are refused because start and end become equal in Double, loud but with the name endNotAfterStart.
- "Dialogue" row in header before Format, BOM before [Events] in a packet header, Actor in place of Name: all behave correctly (A30, D07, D08).

## 3. Shapes that behave correctly or by documented design (one row each; ID = probe ID)
| ID | Shape | Result |
| --- | --- | --- |
| S01 S02 | SRT BOM; BOM only | BOM stripped, cue ok; BOM only gives emptyDocument |
| S03 A02 | CR, CRLF, LF mixed | all cues read |
| S04 S05 S07 S08 S34 | index " 1", "1 ", "+1", 20 digits, "1" + combining mark | badIndex, loud (strict by doc) |
| S06 | index "001" | accepted |
| S09 A29 | zero-length cue | endNotAfterStart, loud; refuses the whole file |
| S10 A43 S33 | overlapping and out-of-order cues | kept in file order |
| S11 S15 S16 S17 S35 S36 S28 A28 | dot instead of comma, 2 or 4 ms digits, negative, minutes 60, double spaces, trailing tab, 3-digit ASS fraction | badTimestamp, loud (strict by doc) |
| S12 A25 | hours 100 | 360001 s, ok |
| S13 S14 A26 A27 | hours 20 digits, Int.max | refused, no trap |
| S18 S19 | empty text cue | missingText, loud, refuses the whole file |
| S21 S22 A23 A24 | U+2028, U+2029 in text | kept as text, not a line break |
| S23 S24 S40 | line holding only U+00A0 or U+3000 inside SRT text | ends the block, next line gives badIndex: documented ("whitespace-only line is blank everywhere"), loud, refuses the whole file |
| S25 S26 | text line with " --> " or only digits | kept as text |
| S27 S29 | timing line with trailing space, with coordinate tail | ok |
| S30 | non-monotonic indexes | accepted (documented) |
| S31 S32 | U+FEFF in text, trailing spaces | kept verbatim |
| S37 S38 S39 S44 A44 A45 A46 A47 A48 D24 D25 D26 | 1 MB lines, 1 MB of blank lines, 100,000 cues or rows, 500,000 override blocks, 1 MB of "{" | no crash, 0.2 s to 3.9 s unoptimised |
| A01 | BOM at start | ok |
| A03 A34 | Style row with fewer fields; colour of 5 digits | skippedStyles record with reason, ok |
| A08 | Dialogue with fewer commas than Format | badDialogueFieldCount, loud |
| A09 | commas in Text | kept |
| A11 A12 | `\N` only, leading or trailing | lines ["",""] and ["","Hi",""]: a blank cue is accepted; plausible, not called a defect |
| A17 | `A\hB` | NBSP kept inside |
| A18 A19 A21 A22 | unterminated "{", stray "}", "{}Hi", "{\b1}" only | as documented: unterminated drops the rest, stray "}" kept, block-only text refused (overrideOnlyText) |
| A30 A31 A32 | Dialogue before Format; no [Events]; Format without Text | typed refusals |
| A35 A36 | upper-case keys, no space after colon | accepted |
| A37 A38 | Comment row; Dialogue in [Fonts] | ignored |
| A39 A40 A41 | `\n`, `\\N`, trailing backslash | `\n` breaks the line, `\\N` gives backslash + break, lone backslash kept |
| A42 | spaces around style | trimmed |
| A49 | second [Events] section | rows read, Format of the first governs |
| A50 | Format with trailing comma | badDialogueFieldCount, loud |
| D02 | negative pts | accepted, cue at negative time (plausible pre-roll) |
| D03 | pts NaN, duration inf, 0, negative | [] |
| D10 D11 | U+2028, U+0085 in packet text | kept as text |
| D12 D13 D14 D28 | two rows in one packet, empty text, spaced style, bad UTF-8 payload | [] or cue as expected |
| D15 D16 D18 D19 | SRT packet: blank line, NBSP-only line, digits only, BOM | blank and NBSP-only lines dropped, others kept |
| D21 D22 D23 | WebVTT packet starting NOTE, STYLE/REGION lines, inline timestamp | kept as text |
| D27 D29 | no header; invalid UTF-8 header | standard Format used, cue ok (styles of the stream header are lost in the second case) |
| D30 | packet `{\an8}Hi` | text "Hi"; the override report is not returned by the decoder (by design, the event carries no report) |
