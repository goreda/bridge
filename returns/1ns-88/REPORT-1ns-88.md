# REPORT 1ns-88 - G-017(h): is the aac seek(0) difference a pure shift? (n7.1 CLI)
Status: EXECUTED (a-d). Product decoder: NOT_RUN (not on the bridge). No audibility
judgement.

## Setup
Signals from 1ns-86: sine440 = 1ns-74 gen_aac.m4a (440 Hz sine, priming edit list);
noise+burst = sig2_aac.m4a (white noise -20 dBFS RMS + 100 ms 1 kHz burst at 0.5 s,
numpy seed 86, 1ns-74 recipe, pts=-1024 edit list confirmed). Decoder: the n7.1
minimal CLI of 1ns-83/1ns-86 (gcc 11.4.0), decodes plain / -ss 0 / -ss 0.0213333
(1024 samples) / -ss 0.0426667 (2048 samples), mono f32le 48 kHz. numpy 2.2.6.
Metrics as in 1ns-86: frames = positions |d| > 1e-7 (~-140 dBFS); mono frame =
sample; windows and relative dB as defined there. Shift s means comparing plain[k]
against other[k+s]; the scan tries every integer s in -2048..+2048 and minimises
the full-overlap difference RMS.

## (a) Lengths and differing range at shift 0
Both signals: plain 144384 samples; -ss 0: 144384 (delta 0); -ss 0.0213333: 143360
(delta -1024); -ss 0.0426667: 142336 (delta -2048). plain vs -ss 0 first..last
differing sample: sine440 0..33640; noise+burst 0..32767. For the frame-shifted
decodes at shift 0 everything differs (the 1024/2048-sample offset).

## (b)+(c) Table (pasted by script)
| signal | pair (shift) | window | frames | ms | peak dBFS | RMS dBFS | relative dB |
|---|---|---|---|---|---|---|---|
| sine440 | -ss 0 (shift 0) | first100ms | 24522 | 700.9 | -17.2 | -30.6 | -9.5 |
| sine440 | -ss 0 (shift 0) | wholespan | 24522 | 700.9 | -17.2 | -39.0 | -17.9 |
| sine440 | -ss 0 (scan-min +1200) | first100ms | 143122 | 2983.0 | -18.0 | -39.9 | -18.8 |
| sine440 | -ss 0 (scan-min +1200) | wholespan | 143122 | 2983.0 | -18.0 | -46.0 | -24.9 |
| sine440 | -ss 0.0213333 (shift 0) | wholespan | 143360 | 2986.7 | -11.2 | -15.6 | +5.4 |
| sine440 | -ss 0.0213333 (natural -1024) | first100ms | 24375 | 680.0 | -18.0 | -31.1 | -9.9 |
| sine440 | -ss 0.0213333 (natural -1024) | wholespan | 24375 | 680.0 | -18.0 | -39.4 | -18.3 |
| sine440 | -ss 0.0213333 (scan-min +1376) | first100ms | 141943 | 2958.0 | -18.0 | -39.7 | -18.6 |
| sine440 | -ss 0.0213333 (scan-min +1376) | wholespan | 141943 | 2958.0 | -18.0 | -45.9 | -24.8 |
| sine440 | -ss 0.0426667 (shift 0) | wholespan | 142336 | 2965.3 | -14.9 | -18.8 | +2.3 |
| sine440 | -ss 0.0426667 (natural -2048 = scan-min) | first100ms | 23274 | 657.6 | -18.2 | -34.3 | -13.2 |
| sine440 | -ss 0.0426667 (natural -2048 = scan-min) | wholespan | 23274 | 657.6 | -18.2 | -42.5 | -21.4 |
| noise+burst | -ss 0 (shift 0 = scan-min) | first100ms | 32000 | 682.7 | -10.0 | -23.9 | -3.4 |
| noise+burst | -ss 0 (shift 0 = scan-min) | wholespan | 32000 | 682.7 | -10.0 | -26.2 | -10.5 |
| noise+burst | -ss 0.0213333 (shift 0) | wholespan | 143360 | 2986.7 | +2.0 | -15.3 | +3.5 |
| noise+burst | -ss 0.0213333 (natural -1024 = scan-min) | first100ms | 31743 | 661.3 | -10.4 | -23.0 | -2.4 |
| noise+burst | -ss 0.0213333 (natural -1024 = scan-min) | wholespan | 31743 | 661.3 | -10.4 | -26.2 | -10.7 |
| noise+burst | -ss 0.0426667 (shift 0) | wholespan | 142336 | 2965.3 | +2.5 | -15.5 | +3.4 |
| noise+burst | -ss 0.0426667 (natural -2048 = scan-min) | first100ms | 30719 | 640.0 | -10.9 | -22.8 | -2.2 |
| noise+burst | -ss 0.0426667 (natural -2048 = scan-min) | wholespan | 30719 | 640.0 | -10.9 | -26.2 | -10.7 |

## (d) Pure shift or not (one line per signal)
- sine440: NOT a pure shift. No integer shift is bit-identical. The scan minima sit
  on whole periods of 440 Hz (+1200 = 11 periods for -ss 0, RMS -45.97 vs -45.34
  dBFS at shift 0; +1376 for -ss 0.0213333, 2400 samples = 22 periods against the
  true alignment, -45.90 vs -45.85), yet leave the whole file differing; at the
  natural shifts the difference is confined to the first 657.6-700.9 ms (peak about
  -18 dBFS; >0.5-LSB only in the first 117-153 ms).
- noise+burst: NOT a pure shift. The scan finds the natural shifts (0, -1024,
  -2048); none is bit-identical; 30719-32000 samples over 640.0-682.7 ms stay
  different (peak -10.0 to -10.9 dBFS, span RMS -26.2 dBFS, >0.5-LSB over nearly
  the whole span).
Contrast with 1ns-86 opus: there the seek(0) difference vanished exactly after a
+312 alignment (bit-identical); the aac seek difference vanishes under no shift.

secret scan: clean
