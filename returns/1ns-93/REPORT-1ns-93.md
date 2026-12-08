# REPORT 1ns-93: G-017 part k, mp3 seek(0) size and cause (Linux, generated signals)

## Setup
- Encodes (EXECUTED): 8.1.3-instinct libmp3lame, -b:a 128k, from the 1ns-86 masters (sine 440 Hz 3 s 48 kHz per 1ns-74; sig2 seed 86 noise+burst per 1ns-86), 144000 samples each. xing = default (writes the LAME/Xing "Info" header frame, encoder field "Lavc62.28"; the LAME library version itself is not printed by ffmpeg). noxing = -write_xing 0 (same options otherwise). File sizes 48813 vs 48429 B, one 384 B frame apart.
- CLIs: n7.1 = 1ns-83 minimal build reconfigured with --enable-demuxer=mp3 --enable-decoder=mp3float added (all other 1ns-83 flags unchanged; gcc 11.4.0). 8.1.3-instinct = /opt/instinct/media/bin/ffmpeg (Lavf62.12.103, decoder mp3float).
- Decode pattern as 1ns-86/89: ffmpeg [-ss 0 | -i FILE -ss 0] -i FILE -f f32le -ac 1 -ar 48000.

## (a)+(b)+(d) table (EXECUTED; both CLIs, both signals)
| file | CLI | plain | in -ss 0 | out -ss 0 | plain vs in: differing (first..last, peak, RMS) | plain vs out |
| sine xing | n7.1 | 144000 | 144000 | 144000 | 0 (bit-identical) | bit-identical |
| sine xing | 8.1.3 | 144000 | 144000 | 144000 | 0 (bit-identical) | bit-identical |
| sine noxing | n7.1 | 145152 | 145152 | 145152 | 0 (bit-identical) | bit-identical |
| sine noxing | 8.1.3 | 145152 | 145152 | 145152 | 0 (bit-identical) | bit-identical |
| sig2 xing | n7.1 | 144000 | 144000 | 144000 | 0 (bit-identical) | bit-identical |
| sig2 xing | 8.1.3 | 144000 | 144000 | 144000 | 0 (bit-identical) | bit-identical |
| sig2 noxing | n7.1 | 145152 | 145152 | 145152 | 0 (bit-identical) | bit-identical |
| sig2 noxing | 8.1.3 | 145152 | 145152 | 145152 | 0 (bit-identical) | bit-identical |
No differing samples anywhere, so no first/last/peak/RMS to report.

## (c) Best integer shift in -2048..+2048 (EXECUTED): 0 for every file and CLI, and the pair is bit-identical already at shift 0 (not only after).

## Start-skip applied (b, EXECUTED)
- xing: demuxer start time 0.023021 s = 1105/48000 (ffmpeg -i prints start 0.023021). The CLI skips the 1105-sample LAME encoder delay and trims the 47-sample tail padding: output 144000 = master length. Content offset vs master: sig2 exactly 0; sine 0 modulo its 109.09-sample period (a -1200 lock = 11 periods gives the same residual 0.0044121 vs 0.0044122 at 0; offset 1105 gives 0.068, ruled out).
- noxing: no skip: output 145152 = 1105 head delay + 144000 content + 47 tail padding; content offset vs master +1105 (sig2, unambiguous).

## Cause (EXECUTED)
xing plain == noxing plain shifted by +1105, bit-identical over all 144000 samples, 0 mismatches, both signals, both CLIs. The audio frames decode to identical samples; the only difference is the trim metadata in the Info header frame (delay 1105, padding 47).

## One line per signal and header shape
- sine, xing: no seek(0) difference; plain output is sample-exact (144000, aligned to master).
- sine, noxing: no seek(0) difference; plain output keeps the 1105-sample delay and 47-sample padding (145152).
- sig2, xing: no seek(0) difference; plain output is sample-exact (144000, aligned to master).
- sig2, noxing: no seek(0) difference; plain output keeps the 1105-sample delay and 47-sample padding (145152).

## Conclusion
mp3 seek(0) difference = 0 samples: plain, input -ss 0 and output -ss 0 are bit-identical for both header shapes on both CLIs. Neither a pure shift (opus was +312) nor a head difference (aac m4a): there is no difference. The header shape changes the PLAIN decode, not the seek: the LAME/Xing Info header makes the CLI apply the 1105+47 trim (sample-exact); without it the delay and padding stay in the output. No audibility judgment (per card). Product decoder NOT_RUN (not on the bridge).
