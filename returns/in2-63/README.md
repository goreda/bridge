# in2-63 EmbeddedCueDecoder: more than one [Events] Format line (F3 of 1ns-87). Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 16:16 UTC (bridge tip 71bc79b0).

## (a) F3 re-read and executed: CONFIRMED, with a correction to how it shows
Read: ASSParser.swift lines 125-131 (`case "events"`): every `format:` line does `eventFields = splitFields(...)`, so each Format line REPLACES the previous one and the LAST Format line before a Dialogue governs it. The decoder appends its Dialogue row at the end of the header. eventsFormatFields in in2-62 returned the FIRST Format line in [Events] (it `return`ed on the first hit). So the decoder built the row for one Format line and ASSParser read it with another.
Ran (EXECUTED, in2-62 product, F3-probe-main.swift, output in F3-probe-output-OLD-product.txt): header "[Events]" + Format "Start, End, Style, Text" + Format "Start, End, Text, Style", payload with a comma. Result: a cue whose lines are ["Default"] (the style name as the text) and whose styleName is the real text "Hello, world\Nsecond line". So the text is swapped with the style, not cut at the comma as the card guessed. With a standard 10-field first Format and Text moved by the second, the row shape does not fit and the result is [] by a bad-timestamp refusal (luck, not a rule). Either way the first-line rule was wrong.

## (b) Change, and why this one
Smallest: eventsFormatFields keeps the LAST Format line in [Events] instead of returning the first (a `found` variable, one comment line). That matches what ASSParser does, so the in2-61 rule (Text last) and the in2-62 rule (Text once) now apply to the Format line the parser really uses. The alternative (refuse when there is more than one Format line) would reject headers the parser accepts correctly (two Format lines, last good), so it was not chosen.
Diff against in2-62: EmbeddedCuePacket.diff (+4 lines, -2 lines, all inside eventsFormatFields). No new file or module. Every other behaviour of in2-62 is kept.
Behaviour note, a header whose FIRST Format line is odd (no Start/End/Text) still gives []: ASSParser throws on that line before it reads the second (case e3).

## (c)/(d) Tests and counts
EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, compiled as module GorAVSubtitles with EmbeddedCuePacket.swift): 101 checks, ALL PASS in both modes, logs byte identical. Count: 83 in in2-62 plus 18 new (every old case unchanged, none edited).
New tests run on the in2-62 product file: 93 PASS, 8 FAIL (new-tests-vs-old-product.txt): e1, e1b, e2c, e2d, e4, e6, e7b, e9. These are the cases where the first and last Format line differ in a way that matters. The other new cases (e2, e2b, e3, e5, e5b, e5c, e5d, e6b, e7, e8) pass on both, mostly because the result was [] already or the first and last lines agree.
New cases: e1/e1b two Format lines both Text-last-once (both orders): last governs, cue correct. e2/e2b/e2c/e2d second line moves Text off the end: []. e3 first odd, second standard: []. e4 first off the end, last standard: cue (was []). e5 Format line outside [Events] before it: does not count. e5d [Events] as last section after other sections: works. e6/e6b three Format lines. e7/e7b duplicate Text in the first or the last line. e8 one line, unchanged. e9 header Dialogue row between two Format lines is dropped.

## FINDING F4 (not fixed, outside the card)
The decoder appends the Dialogue row after the whole header text. If [Events] is not the LAST section of the header (for example a [Fonts] section follows), the row lands in that later section, ASSParser ignores it and the decode returns [] for a good header. Pinned by tests e5b and e5c ("PINS FINDING F4"). Because of this, "a Format line in a section AFTER [Events] must not count" cannot be tested with a decoding header; a Format line in a section BEFORE [Events] is tested (e5). Real Matroska headers usually end with [Events] (not checked against a real file). Option for goreda: insert the row after the Events Format line instead of at the end of the header. Not applied.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real packets, real Matroska ASS headers. No Package.swift change, no stanza.
