# in2-60 EmbeddedCueDecoder, ASS Format line tests (follow-up to in2-57 judgment call 5). Test only, lab: in2.
LAB-BOARD last read: 2026-12-08 14:13 UTC (bridge tip 3539197e).

## Files
EmbeddedCuePacketTests.swift (whole, the 55 checks of in2-57 plus 17 new), EmbeddedCuePacket.swift (UNCHANGED, copied from returns/in2-57), cmp-evidence.txt, log-swift6.txt, log-swift5.txt, SHA256SUMS.
cmp: EmbeddedCuePacket.swift is byte-equal to returns/in2-57/EmbeddedCuePacket.swift (cmp exit 0, sha256 in cmp-evidence.txt). The nine input files in snapshots/LATEST/gorav equal returns/in2-57/INPUT-SHA256S.txt (sha256sum -c OK, same file as cmp-evidence.txt). Source commit read: source_commit 07091c9c (as in in2-57); not 58d81302 (NOT_RUN there).

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files compiled as module GorAVSubtitles with EmbeddedCuePacket.swift, same build as in2-57)
72 checks (55 old + 17 new), ALL PASS in both modes, logs byte identical. Fixtures INVENTED.

## FINDING F1: README judgment call 5 of in2-57 is wrong as written
The in2-57 README says a header whose Format line does not end in Text returns []. Executed result: that holds only when something else breaks. The product file does not refuse a Text-in-the-middle Format by itself:
- (a1) Format "Start, End, Text, Style" and a payload whose text contains a comma ("Hello, world\Nsecond line"): returns ONE cue with lines ["Hello"] and styleName "world\Nsecond line,Default". The text is cut at the first comma and the rest lands in the style field. Silent wrong content, not [].
- (a2) same Format, text without a comma: returns the correct cue (lines ["Hello"], style "Default").
- (a3) Text FIRST ("Text, Start, End"), comma-free text: correct cue. (a4) same Format with a comma in the text: [] (the comma pushes Start into a bad timestamp).
Cause (read in the code, not changed): the decoder fills the Dialogue row in header Format order, and ASSParser splits with maxSplits = field count - 1, so only a LAST Text field can hold commas. The product file and ASSParser were not edited; goreda decides whether to require Text last (return [] otherwise) or accept. in2-60 pins the current behaviour so a later change shows up as a failing test.

## New cases (all in EmbeddedCuePacketTests.swift, names start "in2-60")
(b) Text last: full 10-field, 4-field and 3-field Format return the cue with commas and \N intact.
(a) Text in the middle / first: a1..a4 above.
(c) header without a Format line: [Events] present, no [Events], Format line outside [Events] (ignored), empty Data, invalid UTF-8 header: all fall back to the standard Format and return the cue (regression of existing behaviour).
(d) duplicate Text fields: with a comma in the text, a cue is returned, first Text field wins, text cut at the comma (pinned); comma-free text gives a cue. Duplicate Start also returns a cue with pts and duration passed through.
NOT_RUN: macOS, Package build, 58d81302, real packets.
