# 1ns-126 runbook: product-decoder measurement of G-017
Merges the capture points of 1ns-109 (P1-P7, file set, log shape) with the open claims of 1ns-119 (rows 1-23). For a person with the product tree. Reading and planning only. No decoder fix, no fix proposal (standing ruling: none before the product decoder is measured). FAD = snapshots/2ddfc14e GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift; L3SC = L3SampleConvert.swift; map names onto the product tree (1ns-109 header). "Contradiction" = what the step shows if the claim is wrong (1ns-119 "if wrong" column, expanded).

## Step 0 (Linux, no product tree): build the file set
Per 1ns-109 (a): 10-12 files, ffmpeg CLI, 44100 Hz stereo sine; mp3/ac3 encoder-written mkv + raw; opus ogg + stream-copied mkv; aac m4a + encoder-written mka; one 6 s and one 2 s encoder-written mkv pair (mp3, ac3). Save per file: container, codec, encoder string, ffprobe initial_padding, first-packet pts, duration. Settles: nothing alone; prerequisite for every later row. Contradiction: n/a.

## Step 1 (product tree read, any OS, no run): record the FFmpeg version
File: the product's bundled libavcodec/libavformat version headers or build manifest. Save: version triple per lib. Settles: row 22's version dependence (ac3 .flush exists only in n8.1, ac3dec.c:149-157; aac PNS survives flush in n7.1 and n8.1). Contradiction: version < 8.1 turns row 22's "flush == fresh" into unknown for ac3 even where n8.1 measured it.

## Step 2 (Mac, product decoder): P1 packet stream, both passes
File: FAD:872 (avcodec_send_packet) and FAD:843 (av_read_frame). Save per pass: pts, dts, duration, size, side-data kinds of the first 5 packets; also log the seek call's ticks and flags at FAD:585, :592-593 (referenceOrigin read here). Settles: rows 8, 10, 16, 17, 21; first gate of row 23. Contradictions: landing not last-packet-<=0 (row 8); 6 s mkv landing pts == -5/-23/-7, i.e. the Cue mechanism absent (row 10); aac landing at -21 (row 16); ticks != 0 or referenceOrigin nonzero/nil (row 17; nil also kills row 18's floor, FAD:516); side-data kinds differ pass 2 vs pass 1 (row 21). If P1 differs from the public-file expectation, stop: the class is packet stream, P2-P7 are downstream.

## Step 3 (Mac, product decoder): P5 head floor
File: FAD:513-515 (floor set at open), :557 (declaration), :859 (drop). Save: headFloorTicks value and the pts of every dropped packet, both passes. Settles: rows 18, 19 (with step 2's referenceOrigin). Contradictions: floor value or drop list differs between passes (row 18); a 2 s landing packet is NOT dropped while referenceOrigin == 0 (row 19's arithmetic fails).

## Step 4 (Mac, product decoder): P6 converter and codec freshness
File: L3SC:29 (reinitCount), L3SC:44 (seekCount), gate FAD:598, replacement FAD:617-622, :629. Save: reinitCount and seekCount before the first convert of each pass, and converter/codec instance identity across the seek; record which path ran (m1Converter != nil). Settles: rows 2, 20. Contradictions: reinitCount/seekCount unchanged across the seek, or the same codec object on the converted path (row 20 false; expect the row 1/3/4 heads to reappear); a kept codec yet no head (row 2 false).

## Step 5 (Mac, product decoder): P2 landing frame
File: FAD:693 (avcodec_receive_frame), first frame per pass; note SKIP_SAMPLES side data presence (FAD:792-794). Save: pts, nb_samples, side-data kinds. Settles: rows 1, 3, 4, 22. Contradictions: pass-2 head length != the file's init_pad or head absent on a kept-codec path (row 1); aac pass 2 differs in PCM although step 4 showed fresh replacement (row 3's PNS claim mis-localized); opus pass-2 head != 312 on same context (row 4); frame differs while step 2's packets match (row 22 false on this build).

## Step 6 (Mac, product decoder): P3 first delivered event
File: FAD:670-671 inside emitConvertedChunk (:657-672). Save: trimmedSamples, firstSample, seekTarget, gapFromTarget, delivered byte count of the first chunk, both passes. Settles: rows 15, 19. Contradictions: firstSample differs between passes while steps 2-3 matched (row 19 false: adapter anchoring moves); pass 2 short by one packet on the 2 s mkv (row 15's content loss showing on the product).

## Step 7 (Mac, product decoder): P4 output anchor
File: FAD:746-750 (currentInputDelay, inputStart, m1OutputCursor), :705-740 (filledInputGap). Save: delay value, inputStart, m1OutputCursor, filledInputGap on the first frame of each pass. Settles: supports rows 2, 20 (fresh converter reads delay 0, L3SC:36-37). Contradiction: nonzero or pass-unequal delay on a fresh converter, or a silence gap inserted on pass 2 only.

## Step 8 (Mac, product decoder): P7 tail drain
File: FAD:822-830 (L3SC:104-111). Save: drained chunk count and sizes at EOF, both passes. Settles: no open claim; rank lowest. Contradiction: unequal drain sizes (tail-only effect).

## Step 9 (Mac, product decoder): first-differing-sample report + control
File: whole-session PCM per file. Save per file, in the in2-73 log shape (1ns-109 (d)): pass1/pass2 sample counts, first differing sample index, differing count, max abs diff in LSB, steady-state shift, first frame pts per pass, first two packets per pass, classification ID / H+n / DIFF; plus the seek+newctx control line (repeat pass 2 with a fresh decoder context; on the non-converted path record that it does not replace). Settles: row 23 outright; re-measures rows 1, 6 on the product. Contradictions: any head != init_pad (row 1); a raw mp3/ac3 or init_pad-0 file that differs (row 6 false on the product).

## Claims needing no measurement (1ns-119 rows)
Rows 5, 7, 12, 13: superseded, kept only in the corrected-statement register. Row 9: citation fix (seek.c:163, :165-168), no behavior. Row 11: READ and then MEASURED by in2-78 (nocues + codecdelay0 + fine step); no product dependence (demuxer mechanics on public files). Row 14: a Cue time below 0 is unwritable (unsigned EBML); untestable by construction. Rows 3, 4, 8, 10, 15, 16 are MEASURED on public files and enter the runbook only as product re-measurements via the steps above, not as new public work. Row 6 same. Everything else (rows 1, 2, 17-23) is settled by steps 1-9.

## Order rationale and class separation
Run steps in order: the FIRST capture point that differs from the public-file expectation names the class (P1 packet stream; P2/P3 adapter anchoring; P3-equal-but-bytes-differ converter), per 1ns-109 (c) and (e). State every expectation per file against step 0's recorded init_pad before running: converted path expects ID for every file; kept-codec path expects H+init_pad for init_pad > 0, plus aac PNS DIFF (row 3) and the 6 s landing DIFF (row 10), which are library-conformant, not product bugs. Seeks to t > 0 stay out of scope (in2-73 NOT_RUN). Total: 9 steps; step 0 Linux, step 1 any OS, steps 2-9 Mac with the product decoder.
