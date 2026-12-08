# REPORT 1ns-95: G-017 part l, seek(0) on wav pcm, flac, vorbis in ogg, alac in m4a (Linux, generated signals)

## Setup
- Masters: the two 1ns-86 signals (sine 440 Hz 3 s 48 kHz; sig2 seed 86 noise+burst), 144000 samples f32.
- Encodes (EXECUTED, 8.1.3-instinct): wav = -c:a pcm_s16le; flac = -c:a flac; ogg = -c:a libvorbis -b:a 128k (libvorbis present in 8.1.3-instinct, so libvorbis, not the native encoder); m4a = -c:a alac.
- CLIs: n7.1 = 1ns-83 minimal build, reconfigured for this card with --enable-demuxer=wav,flac,ogg --enable-decoder=pcm_s16le,flac,vorbis,alac added (the 1ns-93 mp3 flags kept; all other 1ns-83 flags unchanged; gcc 11.4.0). 8.1.3-instinct = /opt/instinct/media/bin/ffmpeg.
- Decode pattern as 1ns-93: ffmpeg [-ss 0 | -i FILE -ss 0] -i FILE -f f32le -ac 1 -ar 48000.

## Table (EXECUTED; pasted from measure_1ns95.py; both signals, both CLIs, all 16 rows identical in shape)
| file | CLI | plain | in -ss 0 | out -ss 0 | plain vs in | plain vs out | best shift |
| sine.wav / sig2.wav | n7.1, 8.1.3 | 144000 | 144000 | 144000 | 0 differing (bit-identical) | bit-identical | 0, bit-identical at 0 |
| sine.flac / sig2.flac | n7.1, 8.1.3 | 144000 | 144000 | 144000 | 0 differing (bit-identical) | bit-identical | 0, bit-identical at 0 |
| sine.ogg / sig2.ogg | n7.1, 8.1.3 | 144000 | 144000 | 144000 | 0 differing (bit-identical) | bit-identical | 0, bit-identical at 0 |
| sine.m4a / sig2.m4a | n7.1, 8.1.3 | 144000 | 144000 | 144000 | 0 differing (bit-identical) | bit-identical | 0, bit-identical at 0 |
All lengths are the master length 144000; there are no differing samples, so no first/last/peak/RMS to report.

## alac m4a edit list (EXECUTED)
ffmpeg DOES write an edit list for alac in m4a. Atom walk of sine.m4a (atom_1ns95.py): moov/trak/edts/elst, version 0, 1 entry: segment_duration 3000 (movie timescale 1000 = 3.000 s), media_time 0, rate 1. An identity edit: no priming trim. Contrast with aac m4a (1ns-89), where the elst carries the priming offset and -ss 0 diverges.

## One line per codec
- wav pcm_s16le: ZERO. No codec delay and nothing to trim; PCM starts at sample 0 behind a header.
- flac: ZERO. Lossless, no priming concept in the stream; the demuxer starts at sample 0.
- vorbis in ogg (libvorbis): ZERO. No fixed encoder delay; the ogg granulepos marks the exact end, so the decode is sample-exact from 0.
- alac in m4a: ZERO. Lossless with no priming; ffmpeg writes an edit list but it is identity (media_time 0), so it trims nothing.

## Conclusion
All four are zero: plain, input -ss 0 and output -ss 0 are bit-identical on both CLIs for both signals. No pure shift, no head difference. The one structural note is the alac identity edit list, inert here, in contrast to the aac priming edit list that caused the 1ns-89 difference. No audibility judgment (per card). Product decoder NOT_RUN (not on the bridge).
