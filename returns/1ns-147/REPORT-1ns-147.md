# 1ns-147 G-017 step 0 follow-up: Cue entries of the 10-file set. Lab: 1ns.
Bridge main 01f9bb3f. EXECUTED: ffmpeg/ffprobe CLI on this machine (ffmpeg 8.1.3-instinct, Lavf62.12.103). Public synthetic input only. NO AUDIO SHIPPED, text only. Measurement only: no decoder fix, none proposed, no product decoder run. mkvinfo is NOT present on this box; Cue entries were read by parsing the mkv Cues element (EBML) directly, cross-checked with ffprobe.

## (a) Rebuild
EXECUTED: the ten files rebuilt in /tmp/g017 with exactly the 1ns-141 commands (sine 440 Hz, 44100 Hz, -ac 2, durations 3 and 6; libmp3lame, ac3, libopus, aac; opus mkv stream-copied from the ogg). 10 files present.

## (b) Cue entries per mkv (EXECUTED, EBML parse of the Cues element; times = CueTime x TimestampScale, scale 1000000 = ms)
| file | Cue entries | Cue times (s) |
|---|---|---|
| mp3-3s.mkv | 1 | 0.000 |
| ac3-3s.mkv | 1 | 0.000 |
| opus-3s.mkv | 1 | 0.000 |
| aac-3s.mka | 1 | 0.000 |
| mp3-6s.mkv | 2 | 0.000, 4.989 |
| ac3-6s.mkv | 2 | 0.000, 4.981 |
The non-mkv files (raw .mp3, raw .ac3, .ogg, .m4a) have no Matroska Cues by construction; nothing to list.
Method note: ffprobe packet flags do NOT discriminate here; every audio packet is flagged K (verified on mp3-3s, mp3-6s, ac3-6s), so the Cues element itself was parsed. The first occurrence of the Cues id in the file is the SeekHead reference; the real Cues element sits at the file end (Lavf writes a placeholder plus final Cues).

## (c) The 6 s pair
EXECUTED: yes, both 6 s files have at least 2 Cues, exactly 2 each. They land at 0.000 and at about 4.99 s (mp3 4.989, ac3 4.981, the second cluster start). The first Cue time is 0.000 in all six mkv/mka files even though the first packet pts is negative (mp3 -25 ms, ac3 -6, opus -7, aac -23, per the 1ns-141 manifest): the Cue time is unshifted. This is the file-side fact 1ns-119 row 10's landing argument needs (Cue time 0 beats the shifted negative first pts; the 6 s files satisfy its ">= 2 Cues" precondition, the 3 s files do not, they have 1). What a seek(0) then does is decoder state, NOT_RUN here.

## Limits
Cluster layout is the muxer's default; another muxer or flags can write different Cues. Times are CueTime values only; CueTrackPositions were parsed but are not listed (byte offsets, not times). NOT_RUN: any decode, any seek, any product code, Darwin.
