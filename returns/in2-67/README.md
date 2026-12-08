# in2-67 apply and test R4 and R1 of in2-66. Fix and tests. Lab: in2.
LAB-BOARD last read: 2026-12-08 17:58 UTC (bridge tip 14179450). Taken under the standing queue approval, no repo writes. R2, R3, R5 to R8 not applied.

## Changes (FIXES.diff, two hunks; whole files ASSParser.swift and EmbeddedCuePacket.swift)
- R4, EmbeddedCuePacket.swift:39: the first guard of cues() also requires (pts + duration).isFinite. Built on in2-65.
- R1, ASSParser.swift:277: the final trim of the cue text removes only space and tab (CharacterSet(charactersIn: " \t")) instead of .whitespaces, which holds U+00A0 (the NBSP that "\h" makes). Built on the snapshot file (source_commit 07091c9c). The in2-66 PROPOSED-FIXES.diff also carried an R2 hunk (check on the Dialogue row); it is NOT applied here, only the R1 and R4 lines are. FIXES.diff applied with patch -p1 to the originals reproduces the two returned files byte for byte (checked).

## Other Unicode spaces at the text edge (EXECUTED, edge-space-before-after.md, edge-space-probe-main.swift; before = in2-65 product, after = this return)
Fields: a Dialogue row whose Text is the character plus "Hi", "Hi" plus the character, or the character alone.
| character | position | before | after | |
| --- | --- | --- | --- | --- |
| space | leading | "Hi" | "Hi" |same|
| space | trailing | "Hi" | "Hi" |same|
| space | only | refused: missingText | refused: missingText |same|
| tab | leading | "Hi" | "Hi" |same|
| tab | trailing | "Hi" | "Hi" |same|
| tab | only | refused: missingText | refused: missingText |same|
| NBSP U+00A0 | leading | "Hi" | "U+A0Hi" |CHANGED|
| NBSP U+00A0 | trailing | "Hi" | "Hi" |same|
| NBSP U+00A0 | only | refused: missingText | refused: missingText |same|
| U+3000 | leading | "Hi" | "U+3000Hi" |CHANGED|
| U+3000 | trailing | "Hi" | "Hi" |same|
| U+3000 | only | refused: missingText | refused: missingText |same|
| U+2003 | leading | "Hi" | "U+2003Hi" |CHANGED|
| U+2003 | trailing | "Hi" | "Hi" |same|
| U+2003 | only | refused: missingText | refused: missingText |same|
| backslash-h | leading | "Hi" | "U+A0Hi" |CHANGED|
| backslash-h | trailing | "Hi" | "HiU+A0" |CHANGED|
| backslash-h | only | refused: missingText | "U+A0" |CHANGED|

Reading: leading U+00A0, U+3000 and U+2003 at the start of the text are now kept (before trimmed). Trailing ones, and a text of only such a character, behave as before, because parse() trims the whole line with .whitespaces first (ASSParser.swift:104), a line the card did not ask to change. So a trailing literal NBSP is still lost; only the NBSP made by "\h" survives, since the escape is ASCII until cleanText. Space and tab are trimmed at both edges as before. If goreda wants literal trailing Unicode spaces kept too, line 104 would need the same change; not done.

## Choices
- Text of only "\h" (or "\h\h"): a cue whose line is the NBSP characters. It is valid ASS text; the cue is not refused.
- Block-only text with "\h": "{\an8}\h" is now a cue with one NBSP line and the "\an" override reported. The existing overrideOnlyText refusal stays for text with no visible content: "{\b1}" and "{}" alone are still refused (e5, e5b). The card did not force a change there; the new result follows from "\h" being content.
- Empty and spaces-or-tabs-only text: still missingText (e6, e6b, e6c).

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and 5; prerequisite: the nine snapshot files of in2-57 INPUT-SHA256S.txt, hashes verified, built as module GorAVSubtitles)
- Decoder tests: 158 checks, ALL PASS in both modes, logs identical (log-decoder-swift6.txt, log-decoder-swift5.txt). 144 existing from in2-65, unchanged and green, plus 14 new (h1 to h5d). Changed expectation: none of the 144; the new h5c is labelled CHANGED (a packet text of only "\h" gave [] before, now gives a cue).
- ASSParser text tests: new file ASSParserEdgeTests.swift (the snapshot already has Sources/subtitle-tests/ASSTests.swift, kept unchanged): 28 checks, ALL PASS in both modes (log-asstext-swift6.txt, log-asstext-swift5.txt). CHANGED labels: e3, e4, e12, e12c, e12h.
- Existing snapshot tests (snapshot-tests-both-products.txt, built in Swift 5 mode): ASSTests, SRTTests, SubtitleTrackTests and SubtitlePlanTests print ALL_CHECKS_PASS on both products. SubtitleControllerTests NOT_RUN (needs SubtitleAutoLoad.swift, not among the nine input files).
- New tests against the in2-65 product (old-product-decoder-tests.txt, old-product-asstext-tests.txt), no traps:
  - decoder tests: 151 PASS, 7 FAIL: h1, h1b, h4, h4b (infinite end accepted), h5, h5b, h5c.
  - ASS text tests: 14 PASS, 14 FAIL: e1, e2, e3, e3b, e4, e7b, e9, e11, e12, e12c, e12h, e12i, e12g, e14.
- Differential: differential-main.swift (the in2-65 program, 1536 header shapes) on both products: differential-old-product.txt and differential-new-product.txt byte-identical, and equal to the in2-65 output file. The payloads contain no "\h" and no pts overflow, so the two changes are covered by the h and e tests, not by the differential.
- Interaction with in2-68 (R2, R5, R6, same file): the R1 hunk is line 277 and the R2 check goes on the Dialogue row near line 133; the hunks are far apart. Whether in2-68 applies on top is for that card.

## NOT_RUN
macOS, Package build, the real gorav tree 58d81302, real Matroska ASS headers, SubtitleControllerTests. No Package.swift change, no stanza.
