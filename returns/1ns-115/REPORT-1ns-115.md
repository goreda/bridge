# REPORT 1ns-115: second reader of in2-78 and in2-79, plus independent check of 1ns-112 citations. Base: bridge main 13f7c65f. Swift NOT_RUN on this box; fetches and log reads EXECUTED.

## (a) EXECUTED. sha256sum -c: in2-78 all OK (0 non-OK), in2-79 all OK (0 non-OK).

## (b) in2-78 (EXECUTED reads of the three logs + make_variants.py)
- 12-file table (4 codecs x orig/nocues/codecdelay0) vs log-measure-in2-78.txt: every row MATCHES. orig: seek(0) lands on the 2nd packet (ac3/eac3 27, mp3 1, opus 14), seek+newctx DIFF (len -1536/-1536/-1152/-960); nocues: lands on the 1st packet (-5/-5/-23/-7), ID; codecdelay0: first pts becomes 0, lands 0 (1st), ID. seek firstpts/negative: first packet everywhere.
- Fine-step run on ac3 (log-extra-targets.txt): MATCHES. orig: targets -6..-1 land -5, 0 and above (incl. 1, 26, 27) land 27 - the cut is exactly at the Cue time 0. nocues: targets -6..26 land -5, 27 and above land 27 - the cut is at the second packet pts, i.e. plain "last packet <= target".
- Same-size check of the two byte patches: YES. make_variants.py:33 asserts len(nb) == len(b) after overwriting Cues with one EBML Void (:24-33), and the CodecDelay patch writes a same-width value (:4, :36-40). Offsets and SeekHead untouched by construction (the dangling SeekHead entry is stated).
- Note on my 1ns-112: the orig fine-step (targets -6..-1 land -5) shows index entries BELOW 0 also exist after pass 1 (cluster-derived entries accumulate during reading); the index is not Cue-only. The Cue entry at 0 still wins the backward search for target 0, so the landing claim stands; the "index comes from the Cues" phrasing in 1ns-112 (a) was a simplification.

## (c) in2-79 F1 arithmetic by hand (EXECUTED) + cited lines
- gcd(10^7, 44100): 10^7 = 2^7 * 5^7; 44100 = 2^2 * 3^2 * 5^2 * 7^2; gcd = 2^2 * 5^2 = 100. lcm = 10^7 * 44100 / 100 = 4,410,000,000. Int32.max = 2,147,483,647. 4.41e9 > 2.147e9: OVERFLOW confirmed. At 48000: gcd(10^7, 48000) = 16000, lcm = 30,000,000 < Int32.max, so the input add at 48 kHz is fine while the output add (always 44100) still overflows - exactly in2-79's M-rows.
- Cited lines (snapshots/2ddfc14e): FFmpegSoftwareAudioDecoder.swift:94-101 = AudioMediaTime.add with `den <= Int64(Int32.max)` overflow guard (MATCH); :659 output cursor add at 44100 (MATCH); :740 input cursor add, :741 fail(-19) (MATCH); :751/:763 the origin/emitted-arithmetic failure paths (MATCH within a line: the subtract+catch sits at :750-752, the emit catch at :763). L3SampleConvert.swift:66-68 early ([],0) return before the accounting at :75-79 (MATCH; the accounting lines are :76-79); :29 reinitCount from the shim (MATCH); :92-95 resetForSeek frees and reopens the shim handle (MATCH); :34-39 currentInputDelay without an inputRate guard (MATCH), and the sole caller guards inputRate > 0 at FFmpegSoftwareAudioDecoder.swift:700 (MATCH); :144 maxFrameBytes = 1<<20 (MATCH); :629 converter replacement on seek (MATCH); :760 zero-sample chunk skipped (MATCH).

## (d) 1ns-112 citations, fetched independently (EXECUTED; the two URLs of returns/1ns-112 at tag n8.1, full downloads, not cut at 50 KB)
- matroskadec.c:2001-2002 `if (index_list->nb_elem < 2) return;` - MATCH exact.
- matroskadec.c:2014-2017 av_add_index_entry(track->stream, pos + segment_start, index[i].time / index_scale, ...) - MATCH exact; no CodecDelay term, as claimed.
- matroskadec.c:4155 timecode = cluster + block - codec_delay_in_track_tb - MATCH exact.
- matroskadec.c:4346 timestamp = FFMAX(timestamp, index_entries[0].timestamp) - MATCH exact.
- matroskadec.c:4376-4379 skip_to_timecode = timestamp (ANY) / index_entries[index].timestamp (else) - MATCH exact.
- seek.c:160 - MISMATCH. :160 is `if (timestamp <= wanted_timestamp)`. The backward pick `m = (flags & AVSEEK_FLAG_BACKWARD) ? a : b;` is at seek.c:163, and the keyframe walk 1ns-112 cited as :162-165 is at :165-168. Both seek.c citations in 1ns-112 are three lines low; the cited code exists verbatim at :163 and :165-168, so the claims are unaffected. Corrected cites: seek.c:163 (backward pick), :165-168 (keyframe walk).

## (e) Does in2-78 settle 1ns-112 (d)1 and (d)4?
- (d)1: YES in substance. No raw index dump was produced, but the fine-step run is functionally decisive: the landing cut sits exactly at the Cue time 0 with Cues and exactly at the second packet pts without Cues, 4 of 4 codecs - a Cue entry at time 0 exists and wins the backward search for seek(0). Correction to (d)1's framing: entries below 0 coexist (cluster-derived), so "first index entry = Cue time 0" is not the mechanism; "a Cue entry at 0 beats the -5 entry for target 0" is.
- (d)4: YES, via the only writable direction. A Cue time below 0 cannot be written (CueTime is an unsigned EBML integer; in2-78 (a) skipped cuetimes_neg for this reason), so in2-78 moved the packet to the Cue instead: codecdelay0 makes the first packet pts 0 = the Cue time, and every file then lands on the first packet, seek+newctx ID, 4 of 4. The literal shape (Cue time at or below a still-negative first pts) remains unwritten and untested - it cannot be produced.

Swift NOT_RUN throughout (no swiftc here); all in2-78/in2-79 measurement claims above are reads of their shipped logs and scripts, plus hand arithmetic for (c).
