# REPORT 1ns-86 - G-017(g): size of the seek(0) differences, aac and opus, in dBFS
Status: EXECUTED (all measurements). Product decoder: NOT_RUN (not on the bridge). No audibility judgement; bucket lines are mechanical dBFS only.

## Setup
- Signal 1: 1ns-74 3 s 440 Hz sine, 48 kHz mono (gen_aac.m4a with priming edit list,
  gen_opus.ogg). Measured sine RMS -21.1 dBFS, peak -16.3 dBFS.
- Signal 2 (how generated): numpy, 3 s, 48 kHz mono float. White noise
  (np.random.default_rng(86).standard_normal) scaled to RMS 0.1 = -20 dBFS, plus a
  100 ms 1 kHz sine burst of amplitude 0.5 added at 0.5 s. Encoded with the 1ns-74
  recipes on ffmpeg 8.1.3-instinct: aac 128k (native) into .m4a (first packet
  pts=-1024, so the priming edit list is present) and libopus 96k into .ogg.
- Decoders: aac = the n7.1 minimal CLI of 1ns-83 (reconfigured to add the pcm_f32le
  encoder/muxer; decoder set unchanged; gcc 11.4.0). opus plain = ffmpeg CLI
  8.1.3-instinct. opus seek = PyAV 17.1.0 (libavcodec 62.28.101), thread_count=1,
  1ns-74 variant B procedure: decode pass, container seek(0), codec flush_buffers,
  re-decode to EOF. All compares mono f32le.
- Sanity: PyAV continuous decode vs CLI plain is bit-exact (max |d| = 0.0) for both
  opus signals, so the pairs below are not confounded by decoder-path differences.
- Metrics: difference d = other - plain, samplewise. frames = positions with
  |d| > 1e-7 (~-140 dBFS); mono, so frame = sample. ms = first..last differing
  sample. first100ms window = 4800 samples from the first differing sample (= 0 in
  all rows below); wholespan = first..last differing sample. relative dB =
  RMS dBFS of d minus RMS dBFS of the plain signal over the same window.

## Table (pasted by script)
| codec/pair | signal | window | frames | ms | peak dBFS | RMS dBFS | relative dB |
|---|---|---|---|---|---|---|---|
| aac plain vs -ss 0 (n7.1) | sine440 | first100ms | 24522 | 700.9 | -17.2 | -30.6 | -9.5 |
| aac plain vs -ss 0 (n7.1) | sine440 | wholespan | 24522 | 700.9 | -17.2 | -39.0 | -17.9 |
| aac plain vs -ss 0 (n7.1) | noise+burst | first100ms | 32000 | 682.7 | -10.0 | -23.9 | -3.4 |
| aac plain vs -ss 0 (n7.1) | noise+burst | wholespan | 32000 | 682.7 | -10.0 | -26.2 | -10.5 |
| opus plain vs PyAV seek0+flush, unaligned | sine440 | first100ms | 144000 | 3000.0 | -17.8 | -22.3 | -1.3 |
| opus plain vs PyAV seek0+flush, unaligned | sine440 | wholespan | 144000 | 3000.0 | -17.8 | -22.5 | -1.4 |
| opus plain vs PyAV seek0+flush, aligned +312 | sine440 | first100ms | 0 | 0.0 | none | -inf | n/a |
| opus plain vs PyAV seek0+flush, aligned +312 | sine440 | wholespan | 0 | 0.0 | none | -inf | n/a |
| opus plain vs PyAV seek0+flush, unaligned | noise+burst | first100ms | 144000 | 3000.0 | +2.7 | -17.9 | +2.8 |
| opus plain vs PyAV seek0+flush, unaligned | noise+burst | wholespan | 144000 | 3000.0 | +2.7 | -14.9 | +4.2 |
| opus plain vs PyAV seek0+flush, aligned +312 | noise+burst | first100ms | 0 | 0.0 | none | -inf | n/a |
| opus plain vs PyAV seek0+flush, aligned +312 | noise+burst | wholespan | 0 | 0.0 | none | -inf | n/a |

## Notes
- Opus alignment: the seek0+flush output is exactly 312 samples longer, equal to
  the OpusHead pre-skip (initial_padding=312); the best-shift scan lands on +312
  with residual RMS 0.0, i.e. after alignment the outputs are bit-identical. The
  whole unaligned difference is a pure 6.5 ms time shift of the entire stream.
  The "+576" of 1ns-74/1ns-77 was 576 interleaved s16 stereo values (288 per
  channel) through the AudioResampler s16 path; the native float path shows the
  full pre-skip of 312 per channel.
- aac frame counts are larger than the 1ns-83 s16 counts (sine: 24522 vs 1908
  stereo frames) because the float compare counts the sub-LSB ripple; at a
  >0.5-LSB threshold the sine shows 706 differing samples over 153.2 ms (s16
  rounding-boundary flips account for the s16-era count). noise+burst has 31961
  of 32000 differences above 0.5 LSB.

## Per-codec size lines
- aac/m4a, plain vs -ss 0: ABOVE -60 dBFS peak on both signals (-17.2 and -10.0).
- opus/ogg, plain vs seek0+flush UNALIGNED: ABOVE -60 dBFS peak on both signals
  (-17.8 and +2.7). ALIGNED (+312): below -90 dBFS peak; the difference is zero.

secret scan: clean
