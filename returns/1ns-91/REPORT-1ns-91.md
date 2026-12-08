# REPORT 1ns-91: G-017 part j, where n7.1 raw ADTS -ss lands (Linux, generated signals)

## Setup
- CLI A: n7.1 minimal build from 1ns-83 (mov+aac demuxers, aac decoder, pcm_f32le out), /tmp/rt83/src/ffmpeg, gcc 11.4.0.
- CLI B: 8.1.3, /opt/instinct/media/bin/ffmpeg.
- Files: 1ns-86 signals as raw ADTS per 1ns-89: sine_adts.aac, sig2_adts.aac (3 s). 6 s = same file concatenated once (sine_adts_6s.aac, sig2_adts_6s.aac). Plain f32 refs: 145408 (3 s) / 290816 (6 s) samples, identical for both CLIs.
- Decode pattern: ffmpeg [pre] -i FILE -f f32le -acodec pcm_f32le -ac 1 -ar 48000, where pre = "-ss T" (in), "-noaccurate_seek -ss T" (in-noacc); output seek = -i FILE -ss T (out).
- Landing = content offset of first output sample, found by unique bit-exact window match against plain (probe_1ns91.py; heads_1ns91.py; bracket_1ns91.py).
- Product decoder NOT_RUN (not part of the card).

## Landing, input -ss with accurate_seek (3 s = 6 s, sine = sig2)
| t (s) | true | n7.1 | 8.1.3 |
| 0 | 0 | 51200 | 0 |
| 0.001 | 48 | 51248 | 48 |
| 0.5 | 24000 | 24000 | 24000 |
| 1.0 | 48000 | 48000 | 48000 |
Output length = plain length minus actual landing, checked for every row, 3 s and 6 s.

## Landing, input -ss with -noaccurate_seek (frame floor of t)
| t (s) | frame floor | n7.1 | 8.1.3 |
| 0 | 0 | 51200 | 0 |
| 0.001 | 0 | 51200 | 0 |
| 0.5 | 23552 | 23552 | 23552 |
| 1.0 | 47104 | 47104 | 47104 |

## Landing, output -ss (after -i)
Exact at all four t (0, 48, 24000, 48000), both CLIs, both signals, 3 s and 6 s. Bit-exact from sample 0.

## Extra n7.1 bracket probes (sine, 3 s, input -ss accurate)
t=0.01 -> 51680 (= 51200 + 480, misland). t=0.05, 0.1, 0.2, 0.3 -> exact. t=1.0666 and 1.0667 (around the 51200-sample seam) -> off by +1 sample (51197 / 51202 vs true 51196 / 51201). t=1.1, 2.0 -> exact.

## Fresh-decode head after a correct input seek (3 s; n7.1 and 8.1.3 identical)
Samples until the tail becomes bit-exact vs plain at the landing offset:
| case | sine | sig2 |
| in acc 0.5 | 10807 (225.1 ms), peak -17.5 dBFS | 9792 (204.0 ms), peak -14.9 dBFS |
| in noacc 0.5 | 11255 (234.5 ms), peak -16.1 | 10240 (213.3 ms), peak -10.2 |
| in acc 1.0 | 128 (2.7 ms), peak -49.1 | 128, peak -45.4 |
| in noacc 1.0 | 1024 (21.3 ms), peak -18.3 | 1024, peak -9.1 |
8.1.3 input -ss at t=0 and 0.001: no head, bit-exact from sample 0. n7.1 mislanded rows: content starts +51200 in; at that alignment 1ns-89 measured a 1024-sample head then bit-exact (t=0).

## Conclusion
n7.1 starts at the true position for input -ss at every measured t >= 0.05 s and for output -ss at every t; it does NOT for input -ss below 0.05 s (0, 0.001, 0.01 s), where it jumps +51200 samples (+1066.67 ms, 50 ADTS frames) into the content, identical on 3 s and 6 s files. 8.1.3 starts true at every measured t. No audibility judgment (per card).
