# REPORT 1ns-83 - G-017(f): AAC seek behavior, stock FFmpeg n7.1 minimal CLI build
Status: EXECUTED (CLI build + runs)
Product decoder: NOT_RUN (card scope is FFmpeg CLI only)

## (a) Build
- Source: public n7.1 tarball (ffmpeg-7.1), extracted at /tmp/rt83/src, no patches.
- configure: --disable-everything --disable-asm --disable-x86asm --disable-doc
  --disable-programs --enable-ffmpeg --enable-demuxer=mov --enable-decoder=aac
  --enable-encoder=pcm_s16le --enable-muxer=pcm_s16le --enable-protocol=file
  --enable-filter=aresample,aformat,anull,abuffer,abuffersink,atrim,asetpts,acopy
- Note: the raw s16le muxer's configure name is pcm_s16le. A first attempt with
  --enable-muxer=s16le warned "did not match anything"; corrected via --list-muxers.
- Toolchain: gcc 11.4.0, make -j3. Binary prints "ffmpeg version 7.1".

## (b) Runs and comparison
Input: 1ns-74 3 s aac tone /tmp/rt74/gen_aac.m4a (m4a with edit list).
Output: s16le 48 kHz stereo raw. Counts are int16 sample values; stereo frames in parens.
8.1.3 numbers re-measured from the 1ns-82 raw files (orig_plain/orig_ss0/ss1024).
-ss 1024 rows are compared against plain[1024 frames:] (286720 sample values each).

| build          | variant  | sha256 (short) | diffs vs plain | span samples | span frames | max LSB |
|----------------|----------|----------------|----------------|--------------|-------------|---------|
| n7.1-min       | plain    | 7a12e76c       | -              | -            | -           | -       |
| n7.1-min       | -ss 0    | 2bf2da95       | 3816 (1908 fr) | [0,66789]    | [0,33394]   | 3189    |
| n7.1-min       | -ss 1024 | 9980b567       | 3690 (1845 fr) | [0,65053]    | [0,32526]   | 2902    |
| 8.1.3-instinct | plain    | 20905d95       | -              | -            | -           | -       |
| 8.1.3-instinct | -ss 0    | b3f626af       | 3816 (1908 fr) | [0,66789]    | [0,33394]   | 3189    |
| 8.1.3-instinct | -ss 1024 | 59710328       | 3686 (1843 fr) | [0,65053]    | [0,32526]   | 2902    |

Cross-build (n7.1 vs 8.1.3, same variant): plain 18, -ss 0 14, -ss 1024 22 differing
sample values out of 288768, all +/-1 LSB. The two decoders are bit-near-identical.

## (c) Answer lines
1. -ss 0 difference on stock n7.1: YES. 1908 differing stereo frames, span
   [0,33394] frames, max 3189 LSB. Identical count and span to 8.1.3.
2. Ripple vs continuous decode (fresh decode from frame 2) on n7.1: YES. 1845
   differing frames (3690 samples), span [0,32526] frames; 8.1.3 shows 1843
   frames, same span, same head maximum (2902 LSB).
3. Difference from 8.1.3 numbers: -ss 0 counts identical (1908 fr). Ripple count
   +2 frames on n7.1 (1845 vs 1843). Spans identical. Raw decodes differ by at
   most +/-1 LSB on 14-22 of 288768 values; the seek effects (up to 3189 LSB)
   are three orders of magnitude larger than the build delta.

Conclusion: both the -ss 0 priming difference and the fresh-decode ripple are
present in stock n7.1 with essentially the 8.1.3 numbers. The ripple is not an
8.1.3-instinct-specific artifact.

secret scan: clean
