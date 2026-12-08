# REPORT 1ns-108: second reader of in2-73 and in2-74. Read plus patch only. Base: bridge main 080c6891. Swift NOT_RUN; hash/patch/grep facts EXECUTED.

## (a) EXECUTED. sha256sum -c: in2-73 18/18 OK; in2-74 all OK (0 non-OK lines each).

## (b) EXECUTED. patch -R -p1 returns/in2-74/SRTParser.diff on returns/in2-74/SRTParser.swift: clean; sha256 1ca7d0a54c095aa340861f3798a055d577755363bc28a1fac83878a4fd09a545 = sha256 of returns/in2-72/SRTParser.swift (desk figure confirmed).

## (c) in2-74 (NOT_RUN, read on the returned files)
- The one code line (SRTParser.diff hunk @@ -57,8 +61,8 @@, in the text loop): the R7 condition changed from `(try? parseTiming(lines[i + 1], line: i + 2)) != nil` to `lines[i + 1].contains("-->")`. Everything else in the diff is comments. The throw stays missingBlockSeparator(line: number line); the enum is unchanged.
- Shapes it now catches: a digits-only line directly followed by a line containing "-->" whose timing is INVALID: bad timestamp, dot milliseconds (00:00:03.000), end not after start, no spaces around the arrow, minutes 60 (README test list S20/bad-ts/dot-ms/end-before-start/no-spaces/m60, first text line, CRLF, CR+BOM, third block). A VALID timing after a digits line was and is still caught.
- One it still lets through (README "Residual, not fixed, by design"): a number line followed by a malformed header WITHOUT "-->" (example "00:00:03,000 - 00:00:04,000", single dash) is still absorbed as cue text; a whitespace-padded number line also stays text. New false positive (the stated cost): real cue text "42" + "A --> B" is now refused.
- a4b/a4c reversal check: EXECUTED. diff returns/in2-69/SRTR7Tests.swift returns/in2-74/in2-69-SRTR7Tests.in2-74-changed.swift = exactly two changed lines, 28 (a4b) and 29 (a4c), flipping "stays text" to refused-with-missingBlockSeparator at line 3; no other line differs. Matches the README claim ("flips only those two").
- Log spot checks (EXECUTED greps; note the FAILURES trailer inflates grep -c '^FAIL' by one): n6-it 25 PASS 0 FAIL (README: 25/0 ok); o6-it 11 PASS 14 FAIL (TOTAL line confirms 14); n6-r7 22 PASS 2 FAIL (a4b, a4c); n6-r7c 24 PASS 0 FAIL; o6-r7c 22 PASS 2 FAIL. All as the README says.

## (d) in2-73: five Table A rows vs the logs (EXECUTED greps; log block = "--- variant" headers)
- s102_ac3.mkv, 71 method (prefix/zero/raw): table H+256 len-1280; log-measure-in2-73.txt :549 HEAD+256 len-1280. MATCH.
- s102_mp3.mkv, 102 method (full_drain/zero/s16): table H+1105 len+1105; log :964-ish HEAD+1105 len+1105. MATCH.
- s71_opus_mka.mka, prefix seek-to-first-packet (prefix/firstpkt/raw): table H+312 len-648; log :631 HEAD+312 len-648. MATCH.
- s71d_mp3.mkv, 71 method: table H-47 len-47; log :574 HEAD-47 len-47. MATCH.
- sine6_ac3.mkv, 71 method: table DIFF len+256; log-measure-variants.txt :80 DIFF len+256. MATCH. (Bonus: its "full, no drain" column DIFF len-1280 also matches variants log :97.) No checked row differs.
- Caveat check: summary line 4 ("a NEW decoder context removes the head on every one of these files (seek+newctx exact)") does NOT hold as written for the 6 s mkv files. log-newctx-in2-71-script.txt: s71d_ac3.mkv seek+newctx differs everywhere (max abs LSB 6263.7, 144128 differing samples, first frame pts 32; :43) and s71d_mp3.mkv likewise (max abs LSB 9767.6, first frame pts 24; :54), in both the full-decode and prefix sections (:100, :111). Cause per the report body: in 6 s files seek(0) lands on the SECOND packet (pts 27 / 1), so the first packet is missing entirely - a landing effect, not a head-trim effect; a new context cannot restore a packet it never sees. The 3 s files (s102_*) are exact under seek+newctx (first differing sample None), and seek@first+newctx is exact everywhere shown. The report body (c) discloses the length-dependent landing; only the one-line summary overgeneralizes.

## (e) in2-73 initial_padding vs the 1ns-102 table: every row explained (NOT_RUN, by reading both)
All 1ns-102 files were encoder-written matroska, i.e. exactly the class in2-73 says carries codec initial_padding and a negative-pts first packet:
- 1ns-102 mp3 mkv "+1105 head then bit-identical" = initial_padding 1105. EXPLAINED.
- 1ns-102 ac3 mkv "+256" = initial_padding 256. EXPLAINED.
- 1ns-102 eac3 mkv "+256" = initial_padding 256. EXPLAINED.
- 1ns-102 opus mkv "+312" = initial_padding 312 (the in2-71 opus pre-skip class). EXPLAINED.
- 1ns-102 aac mkv "same length, gross first frame + sparse drift" = Table A s102_aac.mkv DIFF len+0 under both methods; the cause stays in2-71's AAC PNS random_state surviving flush; the init_pad 1024 only surfaces as len+1024 when the seek targets the first packet's pts, and is masked by the PNS difference otherwise. EXPLAINED (two stacked causes, PNS dominant).
No 1ns-102 row is left unexplained. One correction to my own earlier framing (1ns-102/1ns-105): I attributed the returning head to the matroska container start-skip (demux.c:1545/seek.c:742). in2-73's seek+newctx-exact measurement shows the head is DECODER-context state armed once per context (the initial_padding/skip trim applied at open, not re-armed after a same-context flush); the container-level effect is the separate 6 s landing difference. My 1ns-102 observations stand; the mechanism attribution is superseded by in2-73's measurement.

Swift NOT_RUN throughout (prerequisite: a Swift run before any behaviour claim is treated as executed); every in2-73/in2-74 measurement claim above is a read of their shipped logs.
