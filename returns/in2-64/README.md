# in2-64 EmbeddedCueDecoder: place the synthesized Dialogue row inside [Events] (F4 of in2-63). Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 16:37 UTC (bridge tip a36d9757).

## (a) F4 confirmed, and a worse sibling found
EXECUTED before the change: the pinned tests e5b and e5c of in2-63 (header "[Events]" + Format, then "[Fonts]") returned [] on the in2-63 product, as pinned. Cause as in the in2-63 README: the row is appended after the whole header, so it lands in the later section and ASSParser ignores it.
FINDING F5 (new, not in the card): the in2-63 product can crash the process. `return Self.eventsFormatFields(headerText)!` traps when the header has an [Events] section with no Format line and another section after it (the standard Format is appended at the end of the header, in the wrong section, so the scan finds nothing). Executed on the in2-63 product (crash-probe-output.txt, F4-F5-crash-probe-main.swift): header "[Events]\n[Fonts]\nfontname: x.ttf\n" gives "Fatal error: Unexpectedly found nil while unwrapping an Optional value" at EmbeddedCuePacket.swift:77. Same for "[Events]\n[ Events ]\n". A hostile or odd stream header can therefore kill the caller. Fixed here (see below). Not in the in2-57 to in2-63 tests because no case had Events in the middle without a Format.

## (b) Change and why
New private helper insertAtEndOfEvents(text, block): inserts at the end of the LAST [Events] section, that is before the next section header, or at the end of the text when Events is last (then the result is exactly text + block, so Events-last headers are byte for byte as before). Used for the Dialogue row and for the fallback Format line (so the fallback lands inside Events too). With no [Events] section: unchanged (append "[Events]" + standard Format at the end).
Second helper sectionName(line), ASSParser's rule (trimmed line starting "[" and ending "]", inner name trimmed and lower-cased), now used by hasEventsSection, eventsFormatFields and the insertion. Reason: before, the decoder only knew the exact text "[events]" while ASSParser also reads "[ Events ]", and the mismatch left a path where the force unwrap still trapped even after the insertion fix (found while testing: "[Events]\n[ Events ]\n" still trapped in my first draft). The force unwrap is also gone: parseASS now returns nil if no Format can be found.
Smaller option rejected: inserting at the end of the header only when Events is last and else refusing would keep F4. Inserting at a fixed place after the Format line would break Dialogue rows that come after comments or blank lines in the header and would not handle a second [Events] section.
Diff against in2-63: EmbeddedCuePacket.diff, +39 -7 lines (two helpers, three call sites, the nil-safe guard). Larger than the card's "small": the section-rule helper and the crash fix are the extra part. No new file or module.
Choice for a second [Events] section (pinned, f6 series): the row goes to the end of the LAST [Events] section; the last Format line in any [Events] section governs, as ASSParser does.
Behaviour change to know about: a header section written "[ Events ]" is now read as Events by the decoder's Format scan too. Before, the decoder skipped its Format and used its own standard one. Pinned by f11.

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, compiled as module GorAVSubtitles with EmbeddedCuePacket.swift)
129 checks, ALL PASS in both modes, logs byte identical. Count: 101 in in2-63; e5b and e5c keep their place with changed expectations; 28 new checks.
Changed expectations (the cases the card names): e5b (Events then [Fonts]) was [], now the cue. e5c (Events then a section holding a Format line) was [], now the cue, and the Format line outside Events does not count. Everything else from in2-57 to in2-63 is unchanged and passes.
New cases: f1 Events in the middle, f2 Events first with Styles after, f3/f3b Events last (unchanged), f4/f4b blank and comment lines at the end of Events, f5 to f5d next section header with trailing/leading spaces, tab, inner spaces, and "[Events]   ", f6 to f6d second [Events] section, f7 no Events section (unchanged), f8 to f8c Events without a Format line (f8 and f8c need Events in the middle), f9 to f9c in2-61/62/63 rules with Events in the middle, f10 header Dialogue rows dropped, f11/f11b "[ Events ]", f12/f12b pts, duration and malformed payload, f13/f13b the two crash headers.

## (d) New tests against the in2-63 product
new-tests-vs-old-product.txt: 111 PASS, 14 FAIL. The run leaves out 4 checks (f8, f8c, f13, f13b) because on the in2-63 product they trap the whole test process (F5), so they cannot be listed as FAIL lines; the crash is shown by crash-probe-output.txt instead. FAILs: e5b, e5c, f1, f2, f4, f5, f5b, f5c, f5d, f6d, f9c, f10, f11, f12.

## Byte-for-byte check for Events-last headers (EXECUTED)
differential-main.swift runs 1536 cases (4 header prefixes, 8 Format variants including none, odd, duplicate Text and two lines, 6 tails including blank, comment, Dialogue and Comment rows, with and without the final newline, 4 payloads including truncated and override) on both product files. differential-old-product.txt and differential-new-product.txt are identical (cmp in cmp-evidence.txt). The only deliberate difference is "[ Events ]" with inner spaces, which the differential does not include.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real Matroska ASS headers, any real packet. No Package.swift change, no stanza.
