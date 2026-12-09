# in2-111 REPORT: throw cases without a test. Bridge last read 06:54 UTC Dec 9 (tip 01f9bb3f)
Stack 2 module (in2-95 M2 copy), Swift 6.0.3 on Linux. One program p111.swift, output run-p111.txt (19 ROW lines).
EXECUTED: builds and runs on Linux. NOT_RUN: Darwin; checking which cases the existing tests already cover (card text says untested, taken as given). No product or test file patched.

| Case | Input that triggers it (EXECUTED) | Printed |
|---|---|---|
| ASS missingEventsFormat, site 1 | [Events] Format line without Start, End or Text (rows ass-a, ass-b) | missingEventsFormat(line: 6) |
| ASS missingEventsFormat, site 2 | Dialogue after a Format where Text is not the last field (ass-c) | missingEventsFormat(line: 7) |
| ASS missingEventsFormat, site 3 | Dialogue after a Format that names Text twice (ass-d) | missingEventsFormat(line: 7) |
| SRT missingBlockSeparator | integer line directly followed by a line containing "-->" inside cue text, no blank line (srt-a); the next header need not be valid (srt-b) | missingBlockSeparator(line: 4) |
| noSidecars | empty candidate list, with select(.auto), select(.tag), selectPreferred | noSidecars (3 rows) |
| requestedTagAbsent | select(.tag("de")) over en and tr; select(.tag("en")) over only an exact-basename file | requestedTagAbsent(de), requestedTagAbsent(en) |
| duplicateTag | two candidates with the same tag, case-insensitive: en.srt + en.ass; en + EN (any selector, even .auto); selectPreferred with en twice | duplicateTag(en), duplicateTag(EN) |

Notes
1. missingEventsFormat has three throw sites (Format check, Text-not-last, Text-twice). Three rows are needed to cover them; the other two sites share the name.
2. The ASS line number is the file line of the Format or Dialogue row (header rows put Format on line 6 here).
3. duplicateTag runs before any selector: the .auto row and the .tag(tr) row both refuse although the asked tag is not the duplicate. The reported tag is the first duplicate found (original casing of the later one in the en/EN row: EN).
4. requestedTagAbsent keeps the caller's casing; tag("EN") over [en,tr] succeeds (control row).
5. Observed, not a card item: srt-c (number line, then a plain text line, no timing) does NOT throw. "2" and "world" become text lines of cue 1. Only a "-->" line after the number triggers the refusal.
6. selectPreferred(["de"], [en]) resolves like .auto and gives noExactSidecar (control, not one of the three).
