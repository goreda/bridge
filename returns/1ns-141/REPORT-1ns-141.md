# 1ns-141 measurement: step 0 of the G-017 runbook (file set manifest)
EXECUTED: ffmpeg/ffprobe CLI on this machine (ffmpeg 8.1.3-instinct, Lavf62.12.103, libmp3lame + libopus enabled, native ac3/aac). Public synthetic input only (440 Hz sine, 44100 Hz stereo). No decoder fix, none proposed, no product decoder. NO AUDIO SHIPPED: files exist only in the build dir; this report carries text only.

## (a) Exact commands
FF="ffmpeg -hide_banner -loglevel error -y"
S3="-f lavfi -i sine=frequency=440:sample_rate=44100:duration=3 -ac 2"
S6="-f lavfi -i sine=frequency=440:sample_rate=44100:duration=6 -ac 2"
$FF $S3 -c:a libmp3lame mp3-3s.mkv
$FF $S3 -c:a libmp3lame -f mp3 mp3-3s.mp3
$FF $S3 -c:a ac3 ac3-3s.mkv
$FF $S3 -c:a ac3 -f ac3 ac3-3s.ac3
$FF $S3 -c:a libopus opus-3s.ogg
$FF -i opus-3s.ogg -c copy opus-3s.mkv
$FF $S3 -c:a aac aac-3s.m4a
$FF $S3 -c:a aac aac-3s.mka
$FF $S6 -c:a libmp3lame mp3-6s.mkv
$FF $S6 -c:a ac3 ac3-6s.mkv
Per file: container = ffprobe format=format_name; codec = stream=codec_name (a:0); encoder = format_tags=encoder; initial_padding = stream=initial_padding; first packet pts = packet=pts with -read_intervals "%+#1"; duration = format=duration.

## (b) Manifest (10 files, as built)
| file | container | codec | encoder | initial_padding | first pts | duration (s) |
|---|---|---|---|---|---|---|
| mp3-3s.mkv | matroska,webm | mp3 | Lavf62.12.103 | 1105 | -25 | 3.025 |
| mp3-3s.mp3 | mp3 | mp3 | Lavf62.12.103 | 0 | 0 | 3.000 |
| ac3-3s.mkv | matroska,webm | ac3 | Lavf62.12.103 | 256 | -6 | 3.001 |
| ac3-3s.ac3 | ac3 | ac3 | (no tag) | 0 | 0 | 3.030 |
| opus-3s.ogg | ogg | opus | (no tag) | 312 | -312 | 3.007 |
| opus-3s.mkv | matroska,webm | opus | Lavf62.12.103 | 312 | -7 | 3.008 |
| aac-3s.m4a | mov,mp4,m4a | aac | Lavf62.12.103 | 0 | -1024 | 3.000 |
| aac-3s.mka | matroska,webm | aac | Lavf62.12.103 | 1024 | -23 | 3.023 |
| mp3-6s.mkv | matroska,webm | mp3 | Lavf62.12.103 | 1105 | -25 | 6.025 |
| ac3-6s.mkv | matroska,webm | ac3 | Lavf62.12.103 | 256 | -6 | 6.000 |
All match the 1ns-109 (a) expectations: encoder-written mkv carries initial_padding (mp3 1105, ac3 256, opus 312, aac 1024) and a negative first pts; raw mp3/ac3 and the m4a read initial_padding 0; the stream-copied opus mkv keeps 312. The m4a's priming shows as first pts -1024 with initial_padding 0 (mov exposes no initial_padding field). mkv pts are in milliseconds.

## (c) Which 1ns-119 rows this manifest alone settles
None outright (runbook step 0: "settles nothing alone; prerequisite for every later row"). What it fixes, on this build:
- The file-side premise of rows 1, 8, 10, 15, 16, 19: every encoder-written mkv here has the expected initial_padding and a negative first pts (-25/-6/-7/-23 ms), so the expectations the later steps read off step 0 stand for this file set. The 6 s pair exists and differs from the 3 s pair only in duration; row 10's >= 2 Cues landing is NOT shown by this manifest (Cue entries were not dumped; the landing itself is a seek measurement, not a manifest fact).
- Row 6's premise (init_pad 0 files): raw mp3/ac3 and the m4a read 0 here. Consistent; row 6 itself was already MEASURED and stays so.
- Row 22's version footnote: this set was written by n8.1.3 libs (Lavf62.12.103), i.e. a build where ac3_decode_flush exists (ac3dec.c:149-157). The manifest records the build; it does not measure flush behavior.
Does not settle: rows 2, 17, 18, 20, 21, 23 (decoder/product state; steps 1-9), row 19's arithmetic itself (inference), and re-says nothing about the MEASURED rows 3, 4, 8, 10, 11, 15, 16 beyond confirming their file inputs on this build. Rows 5, 7, 9, 12, 13, 14 unchanged (superseded, citation, untestable).

## (d) No audio shipped
Only this text and the EXECUTED-LOG are returned. To reproduce, run the commands above; the build dir is /tmp/g017 on the lab box and is not part of the return.
