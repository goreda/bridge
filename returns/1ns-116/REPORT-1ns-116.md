# REPORT 1ns-116: does the head floor absorb the landing difference? Arithmetic only. Base 13f7c65f. FAD = snapshots/2ddfc14e archive/gor/Packages/gorav/Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift. Reads EXECUTED; arithmetic by hand; Swift NOT_RUN (no swiftc). mkv, encoder-written (ffmpeg 8.1.3), pts in ms, tb 1/1000, start_time 0.

## Table
Target on every row: ticks = 0 with BACKWARD (videoRelativeTarget 0 FAD:585; common = referenceOrigin + 0 = 0 FAD:592; floorTicks 0 FAD:593; av_seek_frame(fc, audio, 0, 1) FAD:616). Floor = headFloorTicks = floorTicks(referenceOrigin) = 0 (FAD:513-515). landingTarget = common = 0 (FAD:637). Open path: landingTarget nil, trim 0; floor drops every pkt with pts < 0 (FAD:859-864, every read).

| codec | len | Cues | target | landing pts | floor drop? | landingTarget | trim (:663-670) | first delivered, seek | first delivered, open | same? |
|---|---|---|---|---|---|---|---|---|---|---|
| ac3  | 6 s | 2 | 0 | 27 (pkt 2) | no | 0 | 0 | frame @ 27 ms | frame @ 27 ms (pkt -5 floor-dropped) | YES (i)(ii)(iv) |
| ac3  | 2 s | 1 | 0 | -5 (pkt 1) | YES | 0 | 0 | frame @ 27 ms (landing dropped, fed from pkt 2) | frame @ 27 ms | YES (i)(ii)(iv)(v) |
| eac3 | 6 s | 2 | 0 | 27 (pkt 2) | no | 0 | 0 | frame @ 27 ms | frame @ 27 ms (pkt -5 dropped) | YES (i)(ii)(iv) |
| eac3 | 2 s | 1 | 0 | -5 (pkt 1) | YES | 0 | 0 | frame @ 27 ms (fed from pkt 2) | frame @ 27 ms | YES (i)(ii)(iv)(v) |
| mp3  | 6 s | 2 | 0 | 1 (pkt 2) | no | 0 | 0 | frame @ 1 ms | frame @ 1 ms (pkt -23 dropped) | YES (i)(ii)(iv) |
| mp3  | 2 s | 1 | 0 | -23 (pkt 1) | YES | 0 | 0 | frame @ 1 ms (fed from pkt 2) | frame @ 1 ms | YES (i)(ii)(iv)(v) |
| opus | 6 s | 2 | 0 | 14 (pkt 2) | no | 0 | 0 | frame @ 14 ms | frame @ 14 ms (pkt -7 dropped) | YES (i)(ii)(iv) |
| opus | 2 s | 1 | 0 | -7 (pkt 1) | YES | 0 | 0 | frame @ 14 ms (fed from pkt 2) | frame @ 14 ms | YES (i)(ii)(iv)(v) |
| aac  | 6 s | 2 | 0 | 0 (pkt 2; 0 <= 0 backward) | no | 0 | 0 | frame @ 0 ms | frame @ 0 ms (pkt -21 dropped) | YES (i)(iii)(iv) |
| aac  | 2 s | 1 | 0 | 0 (pkt 2) | no | 0 | 0 | frame @ 0 ms | frame @ 0 ms | YES (i)(iii)(iv) |

Trim arithmetic (FAD:663-670 calling trimSamples FAD:129-139): delta = target - frameStart <= 0 on every row (0 - 27, 0 - 1, 0 - 14, 0 - 0), so trim = 0 by the `delta.value <= 0` guard (:132; the package test "late audio gap preserves start" pins this); the `count >= chunk.samples` nil-out (:665) is never reached. gapFromTarget = first - 0 = frame start (27/1/14/0 ms) on seek; on open there is no gap reporting (landingTarget nil).

## Reads behind the landings (EXECUTED)
6 s: in2-75 (c) 6 s rows (27/27/1/14, aac 0) and in2-78's 12-file table. 2 s: INFERENCE, not measured for eac3/mp3/opus: in2-75's 2 s ac3 threshold file has 1 Cue and lands pkt 1, the 3 s rows of all four codecs land pkt 1, the Cue-count flip is measured between 4.9 and 5.1 s, and the ~5 s cluster cadence is the muxer's, codec-independent. aac mkv lands 0 at any length (in2-75 rule table: second packet pts is 0, 0 <= 0 selects it).

## Why the same first sample (arithmetic)
With >= 2 Cues the demuxer skips pkt 1 demuxer-side (skip_to_timecode = Cue time 0, in2-75's reading of matroskadec.c :4171-4172/:4379); with 1 Cue the demuxer delivers pkt 1 and the floor drops it (FAD:859-864). Open also drops it. Decoder is fed from pkt 2 in all three cases, landingTarget arithmetic trims nothing (delta <= 0), so the first delivered sample is pkt 2's frame start on every path. This is the D3 == D1 symmetry the FAD:853-858 comment states.

## Rows depending on invisible facts, and the one 1ns-109 capture point that settles each
(i) ALL rows: referenceOrigin = 0 assumed from FAD:486 text + in2-75 log headers; the product tree is unread, and if referenceOrigin is nil the floor is nil (FAD:516) and the 2 s drops do not happen. Settle with P1 (logs referenceOrigin, common, ticks per seek; expect ticks = 0).
(ii) ac3/eac3/mp3/opus rows: same-first-sample assumes avcodec_flush_buffers (FAD:617) + refeed from pkt 2 equals fresh-context decode from pkt 2. Flush semantics are decoder-internal and FFmpeg-version-dependent (ac3 .flush exists only in n8.1), invisible in the adapter text. Settle with P2 (first avcodec_receive_frame pts/nb_samples per pass, compared across passes).
(iii) aac rows: the seek path swaps in a fresh decoder (FAD:598/:618-622), so both paths decode the same packets from fresh contexts; PNS random-state equality on fresh identical input is decoder-internals (in2-71 measured PNS surviving flush; replacement sidesteps it) and invisible here. Settle with P6 (reinitCount/seekCount + converter/decoder instance identity across the seek).
(iv) Trim and firstSample claims, all rows: settle with P3 (first AudioPCMTiming: trimmedSamples, firstSample, gapFromTarget, per pass).
(v) Floor-drop rows (2 s ac3/eac3/mp3/opus): settle with P5 (headFloorTicks value and the dropped-pts list, both passes; expect -5/-5/-23/-7 dropped on both).

Nothing run: Swift NOT_RUN; every claim above is a read of the cited public text or hand arithmetic on it.
