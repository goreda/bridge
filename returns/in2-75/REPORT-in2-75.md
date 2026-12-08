# in2-75 G-017 landing rule: which seek target lands on the first packet (encoder-written mkv, m4a, ogg). Measurement only; the product decoder and the private tree are not touched.
Bridge last read 2026-12-08 22:29 UTC, tip 080c6891 (card in2-75, desk decision 20261209-0130). PyAV 17.1.0 (libavcodec 62.28.101, libavformat 62.12.101), Linux; files encoded with ffmpeg CLI 8.1.3-instinct; FFmpeg source read at tag n8.1 (patch level versus the bundled libs NOT verified). SHA256SUMS lists every file.

## Answer (EXECUTED unless marked)
1. Rule: a backward seek lands on the LAST packet whose pts <= target. To land on the first packet, seek to the first packet's own pts or to any value at or below it (-2^40 also works, it is clamped). seek(0) and seek(start_time) land on the first packet only when the second packet's pts is > 0 AND the container does not shadow the first packet (see 2). The any_frame flag and backward=False did not help in any file.
2. Matroska adds a second effect: with 2 or more Cues, seek(0) lands on the SECOND packet even when the second packet has pts > 0 (ac3, eac3, mp3, opus at 6 s: lands on 27, 27, 1, 14). Cause, executed: the flip happens exactly between 4.9 s (1 Cue) and 5.1 s (2 Cues) of the same ac3 file (log-threshold-*). Read in matroskadec.c n8.1: Cues with fewer than 2 entries are ignored (:2001-2002); otherwise a Cue entry is an index entry at the Cue time with NO CodecDelay shift (:2014-2017), while packet pts have it subtracted (:4155); a seek that resolves to that entry sets skip_to_timecode to the Cue time (0) and drops every packet with a smaller pts (:4171-4172, :4379), which is the first packet (pts -5, -23, -7). With 1 Cue the index comes from the packets (pts -5 ...) and seek(0) finds the first packet. The reading is consistent with all 16 files; it was not isolated with a patched demuxer (NOT_RUN).
3. Cue hypothesis from in2-73 (b): the first Cue points to the second packet. KILLED as stated: the first Cue (time 0) points to cluster 0 whose first block is the first packet (mkv_cues.py, all 10 mkv files, log-cues.txt). The first packet is lost because the Cue TIME (0) is later than the first packet's pts, not because the Cue position is wrong.
4. With a landing on the first packet, seek + new decoder context is bit-exact in all 16 files, aac (m4a and mkv) included. With any landing on the second packet it is not (DIFF, length short by one packet: -1536 ac3/eac3, -1152 mp3, -960 opus, -1024 aac in mkv).

## (c) Table: where each seek lands (pts; * = the first packet) and seek + new decoder context (PCM compare, whole file, as in in2-73)
| file | first 3 pts | seek(0) | seek(start_time) | seek(first pts) | seek(-2^40) | seek(0) any_frame | seek(0) forward | seek+newctx after seek(0) | after seek(-2^40) |
|---|---|---|---|---|---|---|---|---|---|
| aac_3s.m4a | [-1024, 0, 1024] | 0 | 0 | -1024* | -1024* | 0 | 0 | DIFF+0 | ID |
| aac_3s.mkv | [-21, 0, 21] | 0 | 0 | -21* | -21* | 0 | 0 | DIFF-1024 | ID |
| aac_6s.m4a | [-1024, 0, 1024] | 0 | 0 | -1024* | -1024* | 0 | 0 | DIFF+0 | ID |
| aac_6s.mkv | [-21, 0, 21] | 0 | 0 | -21* | -21* | 0 | 0 | DIFF-1024 | ID |
| ac3_3s.mkv | [-5, 27, 59] | -5* | -5* | -5* | -5* | 27 | 27 | ID | ID |
| ac3_6s.mkv | [-5, 27, 59] | 27 | 27 | -5* | -5* | 27 | 27 | DIFF-1536 | ID |
| alac_3s.m4a | [0, 4096, 8192] | 0* | 0* | 0* | 0* | 0* | 0* | ID | ID |
| alac_6s.m4a | [0, 4096, 8192] | 0* | 0* | 0* | 0* | 0* | 0* | ID | ID |
| eac3_3s.mkv | [-5, 27, 59] | -5* | -5* | -5* | -5* | 27 | 27 | ID | ID |
| eac3_6s.mkv | [-5, 27, 59] | 27 | 27 | -5* | -5* | 27 | 27 | DIFF-1536 | ID |
| mp3_3s.mkv | [-23, 1, 25] | -23* | -23* | -23* | -23* | 1 | 1 | ID | ID |
| mp3_6s.mkv | [-23, 1, 25] | 1 | 1 | -23* | -23* | 1 | 1 | DIFF-1152 | ID |
| opus_3s.mkv | [-7, 14, 34] | -7* | -7* | -7* | -7* | 14 | 14 | ID | ID |
| opus_3s.ogg | [-312, 648, 1608] | -312* | -312* | -312* | -312* | -312* | -312* | ID | ID |
| opus_6s.mkv | [-7, 14, 34] | 14 | 14 | -7* | -7* | 14 | 14 | DIFF-960 | ID |
| opus_6s.ogg | [-312, 648, 1608] | -312* | -312* | -312* | -312* | -312* | -312* | ID | ID |
Columns "seek+newctx": ID = bit-identical to the first pass; DIFF+n = differs, pass 2 has n samples more or fewer. alac has no priming (first pts 0), opus in ogg lands on the first page for every target, so those need no special target.

## Rule per container and codec (EXECUTED)
| container, codec | target that lands on the first packet | seek(0) lands there? |
|---|---|---|
| mkv ac3, eac3, mp3, opus, file with < 2 Cues (about < 5 s from this encoder) | 0, start_time, first pts, any negative | yes |
| mkv ac3, eac3, mp3, opus, file with >= 2 Cues (about >= 5 s) | first pts or any negative (-2^40) | no, lands on packet 2 |
| mkv aac (first packet -21, second pts 0) | first pts or any negative | no at any length (second packet pts is 0, so 0 selects it) |
| m4a aac (first -1024, second 0) | first pts or any negative | no (same reason) |
| m4a alac (no priming) | any | yes |
| ogg opus (first -312) | any | yes |
Practical form: seek to a value at or below the first packet pts. -2^40 in stream units worked everywhere here; start_time is 0 in every file and so is NOT that value.

## (b) Cue dump (EXECUTED, mkv_cues.py, own EBML reader; mkvinfo is not on the box)
ac3 3 s: 1 cluster, 1 Cue (time 0 -> cluster 0). ac3 6 s: 2 clusters, Cues 0 and 4992 ms. Threshold files 2, 4, 4.9 s: 1 Cue; 5.1, 6 s: 2 Cues; 11 s: 3 Cues (0, 4992, 9984). TimecodeScale 1000000, CodecDelay 5.33 ms in ac3 (pts -5). The muxer starts a new cluster about every 5 s.

## Not claimed
Product decoder, adapter, private tree, macOS, other FFmpeg versions: NOT_RUN. Why m4a aac lands on pts 0 (an mov index reason) and why ogg lands on the first page for every target: not isolated, hypotheses only. Other muxers (mkvmerge, other encoders) and Cues written by other tools: NOT_RUN. Files are encoder-written by ffmpeg 8.1.3 only; the 5 s cluster size is that muxer's default behaviour as observed, not a property of Matroska.
## EXECUTED vs NOT_RUN
EXECUTED: all measurements here (16 files x 6 targets, 6 threshold files, Cue dumps). Reading: matroskadec.c lines above (raw.githubusercontent.com/FFmpeg/FFmpeg/n8.1/libavformat/matroskadec.c). NOT_RUN: patched demuxer test, mkvmerge files, macOS, product.
Scripts: gen_in2_75.sh, measure_in2_75.py, mkv_cues.py, gen_threshold.sh, make_table.py. Logs: log-measure-in2-75.txt, log-threshold-cues.txt, log-threshold-measure.txt, log-cues.txt.
