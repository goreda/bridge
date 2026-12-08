# REPORT 1ns-94: second-reader review of in2-65 (F6 fix, trim on the header Dialogue filter). Read-only, no Swift run.
Base: bridge main b8be5610. Inputs: returns/in2-65, returns/in2-64, ASSParser.swift snapshot a8153e1a (sha256 4c16b99f..., per in2-57 INPUT-SHA256S.txt). Card sha256 946e63e2ebfe390c (matches the delegation).

## (a) EXECUTED. sha256sum -c in returns/in2-65: 12/12 OK.

## (b) EXECUTED. log-swift5.txt and log-swift6.txt: 144 PASS, 0 FAIL each; cmp: byte-identical.

## (c) EXECUTED. EmbeddedCuePacket.diff applies cleanly onto in2-64/EmbeddedCuePacket.swift; result cmp-equal to in2-65/EmbeddedCuePacket.swift. +2 -2 exactly as the lab says: one comment line and the one filter line (EmbeddedCuePacket.swift:110).

## (d) Trim character sets: EXECUTED (text-level). Both sides trim with the SAME Foundation set: the parser at ASSParser.swift:104 (raw.trimmingCharacters(in: .whitespaces), before the ; skip at :105 and the dialogue test at :132) and the fixed decoder filter at EmbeddedCuePacket.swift:110 ($0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("dialogue:")). Same CharacterSet instance, so membership is identical by construction and the two sides agree on every leading character:
- NBSP U+00A0: Unicode category Zs, inside .whitespaces: trimmed by both; the decoder drops the row, the parser would have parsed it; they agree (no second cue). Pinned by g3c.
- Ideographic space U+3000: category Zs, inside .whitespaces: same as NBSP, agree. Not pinned by a test (g3c covers NBSP only).
- U+FEFF: category Cf, inside NEITHER set: not trimmed; a line starting with it is kept by the filter and is not matched as dialogue by the parser (hasPrefix fails); the line is inert content; they agree. Harmless.
- Newline: never a leading character. Both sides normalise \r\n and \r to \n and split on \n (decoder :107 and :109; parser :85-88), so \n and \r cannot lead a line; agree vacuously.
Character-set membership is NOT_RUN (reasoned from the Foundation definition; prerequisite a Swift run). That both call sites name .whitespaces is EXECUTED. The pre-fix gap was exactly this: the filter tested the untrimmed line while the parser trims, so any .whitespaces-led Dialogue row gave cues.count==2 and [] (F6; in2-65 F6-probe confirms). Closed by :110.

## (e) EXECUTED (from the logs). 129 -> 144: 0 removed, 15 added (g1, g2, g3, g3b, g3c, g4, g4b, g5, g5b, g6, g6b, g7, g7b, g8, g9). All 129 in2-64 names byte-identical across the logs, no expectation changed. new-tests-vs-old-product.txt: 135 PASS 9 FAIL (g1, g2, g3, g3c, g4b, g5, g6, g6b, g9), no traps; 135 + 9 = 144, consistent.

## (f) EXECUTED. in2-65/differential-old-product.txt cmp in2-64/differential-new-product.txt: IDENTICAL (base continuity). in2-65 old vs new: IDENTICAL (the 1536-case Events-last matrix has no indented Dialogue rows, so the one changed line cannot show there; the change is pinned by g1-g9 instead).

## (g) Further shapes: the three named ones resolve clean, no new finding:
- Dialogue row inside a non-Events section: the filter is section-agnostic (:109-111), the row is dropped wherever it sits; the parser never sees it; g5b pins the indented Fonts case. No finding.
- Dialogue row with a TRAILING BOM: the leading side is clean, hasPrefix("dialogue:") matches, the filter drops it (before and after the fix); never parsed. A LEADING BOM row is kept by the filter and not parsed by the parser (Cf defeats :132), inert. Both agree. No finding.
- CR-only line: \r is normalised to \n by both (decoder :107, parser :85-87); a bare CR line break yields an empty line, skipped by the parser (:105) and inert to the filter. No finding.
- Also checked: "Dialogues:" and "Dialogue :" (space before colon) match neither side's hasPrefix("dialogue:") (g8 pins the first); indented Comment rows are kept and ignored by both (g7, g7b pin); ";" comment lines containing "Dialogue:" later in the line are untouched by both (:105 parser skip; the filter only tests the line start).

## ERRATUM for 1ns-92 (d), found while re-reading the parser for this card
ASSParser.swift:84 strips a document-leading U+FEFF (if text.hasPrefix("\u{FEFF}") { text.removeFirst() }) before splitting. My 1ns-92 (d) said a BOM before a first-line "[Events]" is "not a section in either". Wrong on the parser side: the parser strips the BOM and reads the section; the decoder (in2-64 and in2-65) does not treat the BOM'd line as a section and appends its own "[Events]" + standard Format (in2-64:75-82, unchanged in in2-65). Consequence re-derived: the appended Format goes last, and last governs for the parser (:126-131); the row is built by the decoder from its own fields (the standard set on this path), so the row still parses and the cue is still returned. The divergence is only which section the parser credits; the end result is still correct. The 1ns-92 headline (the four shapes "behave the same in both") stands for inner spaces, upper case and trailing comment, and is wrong for the BOM shape as stated; corrected here. NOT_RUN (text-level re-derivation; prerequisite a Swift run).

Swift and macOS NOT_RUN (no toolchain on this machine; the card is read-only). All behaviour claims are text- and symbol-level with the prerequisite stated.
