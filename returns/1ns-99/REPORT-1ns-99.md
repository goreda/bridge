# REPORT 1ns-99: second reader of in2-67 and in2-68. Read plus patch only. Base: bridge main 33d46744. Snapshot ASSParser.swift = 4c16b99f (a8153e1a, = the in2-57 pin). Card sha256 2419670fd8d9aaa7 (matches). Swift NOT_RUN throughout (no toolchain on this lane; the desk does not claim a build either).

## (a) EXECUTED. sha256sum -c: in2-67 19/19 OK, in2-68 18/18 OK.

## (b) EXECUTED (patch + cmp + sha256)
- in2-67/FIXES.diff alone on the snapshot: ASSParser.swift and EmbeddedCuePacket.swift reproduce the returned in2-67 files BYTE-EQUAL (cmp clean).
- in2-68/ASSParser.diff alone on the snapshot: reproduces the returned in2-68 ASSParser.swift BYTE-EQUAL.
- Together, both orders (67-then-68 and 68-then-67): apply with no fuzz, results byte-identical, combined sha256 225e91dbdb8c57da145f552f2969ec459bd8371e762194014d41c61004fd0e10. The lab claim 225e91db... is CORRECT.

## (c) R1 vs R5/R6 interaction, and the refusal shapes (NOT_RUN, read on the returned files)
- Interaction: NONE by reading. R1 touches only the cue-text trim inside cleanText (in2-67 ASSParser.swift:278). R5 reads the Style row Fontsize (in2-68 :180, helper :191-195); R6 reads [Script Info] PlayResX/Y via infoValue (:116, :119, helper :200-205). Neither helper calls cleanText or reads cue text; the only shared surface is the skippedStyles append, which R1 does not touch. The hunks sit far apart, which the clean two-order patch in (b) confirms mechanically.
- R5 refusals (parseFontSize :191-195): isDigits(whole) at :193 refuses nan, NaN, inf, -inf, infinity, +48, -5, 1e2, 1E2, 0x10 and text; the split with omittingEmptySubsequences:false makes ".5" and "48." yield an empty part, refused at :193; "" fails the parts.first guard at :193; "0" and "0.0" pass the grammar and fail v > 0 at :194; 400 digits pass the grammar, Double overflows to infinity, fails isFinite at :194 (stdlib semantics NOT_RUN). Every shape the lab lists is refused by :193 or :194. Yes.
- R6 refusals (parsePlayRes :200-205): whole must be ASCII digits (:202) refuses abc, -5, +5, 1e3, "19 20", "", ".5" (empty whole); a fraction must be digits and all zeros (:203) refuses "1920.5" and "1920."; Int(whole) overflow refuses the 20-digit value (:204); n > 0 refuses "0" and "0.0" (:204). "1920.0" and "1920.000" give 1920 as claimed. Yes.
- Observation outside the listed shapes: "007" and "0001920" pass isDigits and give 7 / 1920 (leading zeros accepted). The lab pins "007" as accepted (f1); not a defect, noted for completeness.

## (d) Vacuous-test check (EXECUTED reads of sources and logs; outcomes NOT_RUN here)
- ASSParserEdgeTests.swift (28 checks, read in full): old-product log in2-67/old-product-asstext-tests.txt ends TOTAL PASS 14 FAIL 14, matching the README. The 14 that pass on the unfixed parser (e5, e5b, e6, e6b, e6c, e7, e8, e10, e10b, e12b, e12d, e12e, e12f, e13) each assert a concrete outcome (a specific refusal case, exact lines, styleName/index/times) and can fail (e7 fails if space/tab stop trimming; e5 fails if {\b1} becomes a cue; e12b fails if the :104 line trim changes). NONE vacuous.
- ASSParserR2R5R6Tests.swift (74 checks, read in full): old-product log in2-68/old-product-asstests.txt ends TOTAL PASS 20 FAIL 54, matching the README; 20 + 54 = 74. The 20 that pass unfixed (r1, r2c, r2d, r2h, r2i, r3, f1 x6, f2 '' / 'abc' / '4 8', f3, p1 '1920' / '  1080  ' / '384', p6) are unchanged-behavior pins with concrete assertions; none vacuous (r2h fails if the R2 guard fires on Comment rows; r2d fails if it fires on the first Format). Closest to vacuous: f2 '', 'abc', '4 8' pass on both products for the SAME reason (old Double(String) also returns nil), so they pin the refusal surface but do not discriminate the new grammar. Real negative pins, not vacuous.
- Counts cross-check: 14 + 14 = 28 and 20 + 54 = 74, consistent with the check() totals.

## (e) Judgment calls for goreda (list only, no recommendation)
H-0859 (in2-67, R1 edge semantics):
1. Asymmetry: only the NBSP that "\h" makes survives at both text edges; a literal leading U+00A0 / U+3000 / U+2003 is now kept, a literal trailing one is still lost (the line trim at ASSParser.swift:104 was not changed; in2-67 README leaves :104 to goreda).
2. A text of only "\h" is now a cue with one NBSP line (was missingText; e3/e3b, decoder h5c CHANGED).
3. "{\an8}\h" is now a cue plus an override report (was overrideOnlyText; e4 CHANGED) while "{\b1}" and "{}" stay refused: accept the new definition of content.
H-0860 (in2-68, R2 / R5 / R6):
1. SIDECAR CHANGE: an .ass whose [Events] Format has Text not last, with a Dialogue row, is now refused whole (missingEventsFormat at the row), even when no text holds a comma (r2b, r3b CHANGED; probe A10; no fallback). goreda accepts or rejects.
2. Error-name reuse: a trailing-comma Format now throws missingEventsFormat where the old parser threw badDialogueFieldCount (r2f, probe A50).
3. PlayRes records reuse skippedStyles (reason "bad PlayResX" / "bad PlayResY") instead of a new Document field; the README says a separate field would touch Document, SubtitleTrack and the plan code. Accept the reuse or ask for the field.
4. Precedence change: a bad PlayRes line after a valid one keeps the valid value and adds a record (p5 CHANGED; before it overwrote the value with nil).
5. R5 strictness: fontsize now refuses shapes Double(String) accepted ("1e2", "48.", ".5", hex, signs). Accept the stricter surface.

Swift and macOS NOT_RUN; every behaviour claim above is a source read (prerequisite: a Swift run, which the lab logs claim on Linux swiftc 6.0.3).
