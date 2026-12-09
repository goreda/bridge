# 1ns-150: second pass on the 1ns-147 Cue entries, independent method. Lab: 1ns.
Bridge main 1079bc9a. EXECUTED: ffmpeg/ffprobe CLI (ffmpeg 8.1.3-instinct, Lavf62.12.103). Public synthetic input. Text only, NO AUDIO SHIPPED. No decoder fix, none proposed, no decoder run.

## Method (independent of 1ns-147)
1ns-147 read the Cues by a byte-pattern search for the Cues element id, then walked CuePoint/CueTime children. This pass used two different reads:
- Parser 2: a structural top-down EBML walk. It parses the EBML header, locates the Segment by element id at top level, walks the Segment's direct children skipping every element by its declared size, descends only into Info (TimestampScale) and Cues, and reads CuePoint/CueTime by tree position. No byte search anywhere; a false id match inside other data cannot fool it.
- Demuxer read: ffprobe -read_intervals "5%+#1" on the 6 s files. The matroska demuxer seeks through its index, which is built from the Cues; the first packet returned shows where the index lands.

## Rebuild (EXECUTED)
The six mkv/mka files rebuilt with the 1ns-141 commands (same as 1ns-147). 6 files.

## Cue entries by parser 2 (EXECUTED)
| file | Cue entries | Cue times (s) |
|---|---|---|
| mp3-3s.mkv | 1 | 0.000 |
| ac3-3s.mkv | 1 | 0.000 |
| opus-3s.mkv | 1 | 0.000 |
| aac-3s.mka | 1 | 0.000 |
| mp3-6s.mkv | 2 | 0.000, 4.989 |
| ac3-6s.mkv | 2 | 0.000, 4.981 |
TimestampScale 1000000 (ms) in all six, read through Info this time, matching 1ns-147.

## Demuxer cross-check (EXECUTED)
- mp3-6s.mkv: index seek to t=5 returns first packet pts 4.990 (second cluster, Cue at 4.989).
- ac3-6s.mkv: index seek to t=5 returns first packet pts 5.010 (second cluster region, Cue at 4.981; ac3 frames are 32 ms).
- mp3-3s.mkv: index seek to t=5 (past the end) returns the last packet, 2.979; no second cluster exists to land on.

## Comparison with 1ns-147
Counts identical for all six files (1, 1, 1, 1, 2, 2). Times identical to the millisecond (0.000; 4.989; 4.981). The demuxer's index lands on the same two clusters. The 1ns-147 table stands: the 6 s pair has exactly 2 Cues at 0.000 and about 4.99 s, each 3 s file has 1 Cue at 0.000, and the first Cue time is 0.000 despite negative first packet pts.

## Limits
Cluster layout is the muxer default. NOT_RUN: any decode, any seek in a product decoder, Darwin, any product code.
