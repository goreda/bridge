# in2-78 G-017: isolating the Matroska landing cause (measurement; no claim about the product decoder)
Bridge last read 2026-12-08 22:56 UTC (tip f12ffd63). FFmpeg CLI 8.1.3 and PyAV 17.1.0 (libavformat 62.12.101) on Linux. macOS NOT_RUN.

## (a) Variants, EXECUTED (make_variants.py; same size, no re-encode, no remux)
Files: encoder-written 6 s mkv (ac3 192k, eac3 192k, mp3 128k, opus 96k), same signal as in2-75.
- orig: as written.
- nocues: the Cues element overwritten by one same-size EBML Void element. Offsets stay valid. SeekHead still lists Cues (dangling). log-cues-in2-78.txt shows cues=0.
- codecdelay0: CodecDelay set to 0 (same width). Cue times stay as written (0 and 4992). First packet pts becomes 0.
- Cue time rewritten earlier than 0: NOT produced. CueTime is an unsigned EBML integer, a value below 0 cannot be written, and the first packet pts is -5 to -23 (negative). codecdelay0 is the reversed test instead (move the packet to the Cue, not the Cue to the packet).

## (b) Landing pts per variant and target (EXECUTED, measure_in2_75.py unchanged, log-measure-in2-78.txt)
| file | first 3 pts | variant | seek 0 / start_time lands | seek first pts / very negative lands | seek+new ctx at seek 0 |
|---|---|---|---|---|---|
| ac3 | -5 27 59 | orig | 27 (2nd) | -5 (1st) | DIFF, len -1536 |
| ac3 | -5 27 59 | nocues | -5 (1st) | -5 | ID |
| ac3 | 0 32 64 | codecdelay0 | 0 (1st) | 0 | ID |
| eac3 | -5 27 59 | orig / nocues / codecdelay0 | 27 / -5 / 0 | -5 / -5 / 0 | DIFF len -1536 / ID / ID |
| mp3 | -23 1 25 | orig / nocues / codecdelay0 | 1 / -23 / 0 | -23 / -23 / 0 | DIFF len -1152 / ID / ID |
| opus | -7 14 34 | orig / nocues / codecdelay0 | 14 / -7 / 0 | -7 / -7 / 0 | DIFF len -960 / ID / ID |
Fine steps on ac3 (log-extra-targets.txt): orig lands -5 for targets -6 to -1 and 27 for 0 and above (including 1, 26); nocues lands -5 for targets -6 to 26 and 27 from 27. So with Cues the cut is exactly at the Cue time 0; without Cues it is at the second packet pts 27 (last packet with pts <= target).
Variants other than orig: seek + new decoder context is bit-exact (ID) in all 8 nocues and codecdelay0 files at every target. Orig: bit-exact only when the seek lands on the first packet.

## (c) Cue-time hypothesis
- Cues are the cause: removing them (nocues) puts every landing on the first packet. EXECUTED, 4 of 4 files.
- The reading "Cue time 0 is later than the first pts after the CodecDelay shift": supported. Removing the shift (codecdelay0) while the Cues stay also lands on the first packet, 4 of 4. Not tested: a Cue time earlier than 0 (cannot be written).
- Status: CONFIRMED for these four encoder-written mkv files with FFmpeg 8.1.3, by two independent variants plus the source rule below. NOT shown: real-world mkv from other muxers, other tools, files with more than 2 Cues (in2-75 saw 2 or 3, same result), and the product decoder (claim nothing).

## (d) Source read (FFmpeg n8.1, libavformat/matroskadec.c, copy /tmp/ffsrc75, NOT the 8.1.3 CLI build's own tree; tag and CLI patch level may differ)
- matroska_read_seek :4329. :4344-4345 no index entries then goto err (generic search path, which gives the nocues result). :4346 timestamp = max(timestamp, first index timestamp). :4373-4379 skip_to_timecode = the index entry timestamp (the Cue time, no CodecDelay shift) unless AVSEEK_FLAG_ANY.
- matroska_parse_block :4166-4171: while skip_to_keyframe is set, a packet whose timecode is below skip_to_timecode is dropped, comment "Timecode may be negative due to codec delay offset". So the first packet (-5) is dropped against skip_to_timecode 0 and the landing is the next packet (27).
- Matches every row of (b). Could not check: that the CodecDelay shift is applied to `timecode` before :4171 (inferred from the comment and the codecdelay0 result, not traced line by line); the 8.1.3 build's exact source; any other demuxer.

## Practical form (EXECUTED): seek to the first packet pts or below it (or -2^40), or remove the shift in the container; seek(0) with Cues drops the first packet.
## NOT_RUN: macOS, AVFoundation, product decoder, a tool that rewrites Cue times (none on this box).
Files: gen_in2_78.sh, make_variants.py, measure_in2_75.py and mkv_cues.py (copied unchanged from in2-75), logs. The mkv files are NOT in the archive (card: no audio files); regenerate with gen_in2_78.sh then make_variants.py.
