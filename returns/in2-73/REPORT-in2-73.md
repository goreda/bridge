# in2-73 G-017 reconcile: in2-71 (mp3, ac3, eac3 bit-exact) vs 1ns-102 (open-context seek(0) shows extra head frames). Measurement only; the product decoder and the private tree are not touched.
Bridge last read 2026-12-08 21:57 UTC, tip c8af183c (cards in2-73, desk decision 20261209-0100). PyAV 17.1.0, libavcodec 62.28.101, libavformat 62.12.101 (Linux); signals encoded with ffmpeg CLI 8.1.3-instinct. Full tables: tables.md. SHA256SUMS lists every file.

## Answer in four lines (EXECUTED)
1. The two earlier tables do not disagree about the decoder. They measured DIFFERENT FILES. in2-71's mp3, ac3 and eac3 were raw .mp3/.ac3/.eac3 files (and mkv remuxes of them); 1ns-102's were matroska files written straight by the encoder.
2. The variable is the file: an encoder-written mkv carries codec initial_padding (mp3 1105, ac3 256, eac3 256, opus 312, aac 1024) and a first packet with a negative pts. A raw file, or an mkv made by `-c copy` from a raw file, has initial_padding 0. On a same-context seek only the first kind shows extra head samples, exactly initial_padding long.
3. Not the variable: how much was decoded first (prefix or whole file), the end-of-file drain, the resampler per pass, the seek target (0, stream start_time, first packet pts), the signal (sine or sine+noise), the PyAV seek flags only change where seek lands.
4. A NEW decoder context removes the head on every one of these files (seek+newctx exact), so the head is decoder state armed once per context, as in2-71 found for opus.

## (a) Method (EXECUTED)
Scripts, no audio shipped: make_signals.sh (in2-71, unchanged), gen_1ns102.sh (1ns-102, unchanged; ran with its own /opt ffmpeg path), remux.sh (stream copy, container swap), make_signals_mkv.sh (in2-71 signal straight to mkv), make_variants.sh (signal and length swap), measure_in2_73.py (matrix), landing.py (first packets after seek), measure_seek0_from_in2-71.py (new-context check, unchanged copy). Logs: log-measure-in2-73.txt, log-measure-variants.txt, log-landing*.txt, log-newctx-in2-71-script.txt. 34 files, 16 variants each.
Base methods: 71 = decode a prefix (3 s of 6 s, 1.5 s of 3 s), seek to stream origin, decode again, raw decoder output. 102 = decode whole file incl. the final NULL drain, seek(0), decode again, each pass through a fresh s16 stereo resampler. Pass 2 is compared with pass 1 sample by sample. Status: ID = identical; H+n = pass 2 has n extra head samples, then equals pass 1; DIFF = other.
Noise floor: reopen (new container, new decoder) is ID in every file, every variant.

## (b) Table: variable by codec (status of pass 2 vs pass 1 on a same-context seek)
Codec columns use the encoder-written mkv of 1ns-102 (init_pad > 0) unless the row says otherwise. Per-file rows: tables.md Table A, per-variant rows: Table B.
| variable (one change at a time) | mp3 | ac3 | eac3 | opus | aac |
|---|---|---|---|---|---|
| 71 method (prefix, seek 0, raw) | H+1105 | H+256 | H+256 | H+312 | DIFF |
| 102 method (full+drain, seek 0, s16) | H+1105 | H+256 | H+256 | H+312 | DIFF |
| depth: prefix / full no drain / full + drain | same | same | same | same | same |
| EOF drain state (full no drain vs drain) | no effect | no effect | no effect | no effect | no effect |
| resampler per pass (raw vs s16) | no effect | no effect | no effect | no effect | no effect |
| seek target 0 vs start_time (both 0 here) | same | same | same | same | same |
| seek target first packet pts | H+1105 | H+256 | H+256 | H+312 | DIFF (+1024 samples with full decode) |
| PyAV flags backward vs forward (seek 0) | forward lands later: H-47 | DIFF | DIFF | DIFF | DIFF |
| container, same codec, raw file (init_pad 0) | ID | ID | ID | H+312 (ogg) | DIFF (m4a, PNS) |
| container, mkv by stream copy from raw | ID (init_pad 0) | ID (init_pad 0) | ID (init_pad 0) | DIFF, init_pad stays 312 | DIFF (PNS; m4a to mkv init_pad 0) |
| container, encoder-written mkv (init_pad > 0) | H+1105 | H+256 | H+256 | H+312 | DIFF |
| signal: sine (3 s, 6 s) vs sine+noise (3 s, 6 s), mkv | same head | same head | same head | not run | not run |
| new decoder context on the seek, landing on the first packet | ID | ID | ID | ID (in2-71) | ID (in2-71) |
Opus and aac keep the in2-71 causes (pre-skip armed at open; aac PNS generator in the m4a/mka files). mp3, ac3 and eac3 now show the same class as opus when the file carries initial_padding.

## (c) Which table describes which player (EXECUTED, same file, both methods)
On the SAME file the two methods give the same status (Table A columns 3 and 4): both show H+n for mkv with init_pad > 0 and ID for raw files. So "a player that plays to the end and loops" (seek 0 after EOF, the 102 shape) and "a player that seeks mid-playback" (the 71 shape, restricted to seek to 0 here) do not differ by method. What decides it is whether the file carries encoder delay in codec parameters (mkv, ogg opus) or not (raw mp3, ac3, eac3). A looping player on a raw mp3 or ac3 file would match the in2-71 table; on an mkv from an encoder it matches the 1ns-102 table. Seeks to t > 0 are not measured (NOT_RUN).
Landing differs by file length, not by method: in direct-encoded mkv, seek(0) lands on the first packet (pts -23, -5, -7) in 3 s files and on the SECOND packet (pts 1, 27, 14) in 6 s files, for both signals (log-landing.txt, log-landing-variants.txt). That explains the len-1280 and DIFF cells in Table A for s71d and sine6 files: the first packet is missing, on top of the missing trim. Seeking to the first packet's own pts gives a clean H+n there. Reason for the length dependence (matroska cue placement?) is a hypothesis, NOT_RUN.
Where in2-71's report said "ac3, eac3, mp3 are bit-exact with the libs": true for its files; its inference "the cause for them lies above the libs" is too strong. For mkv with initial_padding the head is a libav decoder-context effect (new context removes it). The adapter reading in the in2-71 candidates still applies: the converted path installs a new codec per seek, the non-converted path (m1Converter == nil) does not.

## (d) Not claimed
Product decoder, adapter, private tree, macOS, other FFmpeg versions: NOT_RUN. Why raw .mp3/.ac3 stay ID although their first packet carries a skip-samples entry at open (ffprobe shows skip 1105 on the first mp3 packet): not isolated; PyAV does not expose packet side data, so what the demuxer attaches after a seek was not read. Hypothesis only. Source line numbers from in2-71 (tag n8.1) were not re-checked.

## EXECUTED vs NOT_RUN
EXECUTED (Linux, PyAV 17.1.0): everything in (a) to (c), 34 files, scripts and logs here. NOT_RUN: product decoder, adapter, macOS, FFmpeg other than 8.1/8.1.3, seek to t > 0, mp3/ac3/eac3 packet side data after seek, matroska cue explanation, signal swap for opus and aac, any claim about the private tree. Judgment calls: prefix = half the file; "init_pad" is ffprobe's initial_padding; file names s71_* = in2-71 files, s102_* = 1ns-102 files, s71d_* = in2-71 signal encoded straight to mkv, noise3/sine6 = signal and length swaps.
