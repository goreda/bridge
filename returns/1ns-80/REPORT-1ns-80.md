# 1ns-80: aac, mp3, opus head digests: decoder or harness (card G-017 part d)

EXECUTED on Linux. Versions: ffmpeg 8.1.3-instinct (CLI), PyAV 17.1.0
(libavcodec 62.28.101), numpy 2.2.6. Inputs: the 1ns-74 tones
(/tmp/rt74/gen_aac.m4a, gen_mp3.mp3, gen_opus.ogg). Head = first 400
per-channel samples = 1600 B of stereo s16le. Product decoder NOT_RUN
(GorAVFFmpegAdapter / FFmpegSoftwareAudioDecoder: not on the bridge,
prerequisite: private gorav tree).

Commands:
(a) 8x: ffmpeg -v error -i FILE -f s16le -ac 2 -ar 48000 run.raw; sha256sum of
    the whole file and of head -c 1600.
(b) probe_1ns80.py (attached): 8 fresh opens in one process per variant.
    P1 = as 1ns-74 (AudioResampler s16/stereo/48000, default threads);
    P2 = codec_context.thread_count=1, no resampler (native fltp decoded,
    converted to s16 stereo with numpy outside PyAV).
(c) ffmpeg -v error -ss 0 -i FILE (same output args) vs plain decode.

Table (pasted from script output):
| codec | variant | runs | distinct digests | first differing sample |
|---|---|---|---|---|
| aac | CLI 8x, full / head | 8 | 1 / 1 | - |
| aac | P1 PyAV default+resampler | 8 | 1 (head: 1) | - |
| aac | P2 PyAV t1 native+numpy | 8 | 1 (head: 1) | - |
| aac | CLI -ss 0 vs plain | 2 | 2 | byte 0 (stereo sample 0); 4938 bytes differ, same length |
| mp3 | CLI 8x, full / head | 8 | 1 / 1 | - |
| mp3 | P1 PyAV default+resampler | 8 | 1 (head: 1) | - |
| mp3 | P2 PyAV t1 native+numpy | 8 | 1 (head: 1) | - |
| opus | CLI 8x, full / head | 8 | 1 / 1 | - |
| opus | P1 PyAV default+resampler | 8 | 1 (head: 1) | - |
| opus | P2 PyAV t1 native+numpy | 8 | 1 (head: 1) | - |
| opus | CLI -ss 0 vs plain | 2 | 1 | - (byte-identical) |

Digests: CLI plain aac 20905d95..., mp3 56730976..., opus d6b1acf4...;
P1 equals the CLI plain digest for all three codecs (cross-check). aac with
-ss 0: b3f626af... (differs from plain). P2 digests differ from P1 by design
(numpy conversion instead of swresample).

(d) one line per codec:
- aac: equal across runs in every non-seek variant; the variant that first
  changes the result is CLI -ss 0 (b3f626af vs 20905d95, differs from sample
  0, same length) -> decoder-like: the seek(0) difference reproduces with the
  ffmpeg CLI alone, no PyAV (1ns-78 showed it is not AAC decoder state, so it
  is demuxer/pipeline-side).
- mp3: equal across all 8 runs in CLI, P1 and P2; the 1ns-74 4-open/4-digest
  instability does not reproduce in a clean loop -> harness-like
  (environment-dependent; 1ns-79 found no decoder-side source).
- opus: equal across all runs in every variant; CLI -ss 0 byte-identical to
  plain; the 1ns-74 reopen instability (~17 samples in [1360,1404]) does not
  reproduce -> harness-like for the instability. The deterministic seek(0)
  +576 count effect was not exercised by any 1ns-80 variant (CLI -ss 0 is a
  different path than PyAV container.seek(0)+flush) -> cannot tell from these
  variants; the 1ns-77 source mechanism stands for the PyAV path.

secret scan: clean
