# 1ns-79: mp3 first-frame non-determinism (card G-071c)

EXECUTED. n7.1 tarball (codeload.github.com/FFmpeg/FFmpeg tag n7.1). Files
read: libavcodec/mpegaudiodec_float.c, mpegaudiodec_fixed.c,
mpegaudiodec_template.c, mpegaudiodsp_template.c, avcodec.c,
libavformat/mp3dec.c. No gorav tree/code. Swift/macOS NOT_RUN.

Candidates, file:line:
- Bit reservoir (ctx->last_buf / last_buf_size): zeroed at open (priv_data is
  av_mallocz, avcodec.c:204) and reset by mp_flush
  (mpegaudiodec_template.c:1628). Deterministic function of the input bytes.
- Dither: no RNG anywhere. dither_state (template.c:92) feeds the synthesis
  rounding at :1544; the fixed build carries low bits as rounding residue
  (mpegaudiodsp_template.c:56-64), the float build returns the float verbatim
  (:35-40). Seeded 0 at open and reset by mp_flush (:1629). Deterministic.
- Threading: caps are CHANNEL_CONF|DR1 only (mpegaudiodec_float.c:85-86,
  :102-103, :119-120, :136-137); no frame threading on this path; only
  ff_thread_once static-table init (:313), idempotent.
- Uninitialised state: none found on the first-frame path; decode state lives
  in the zeroed priv_data, and mp_flush (:1624-1630) re-zeroes synth_buf,
  mdct_buf, reservoir size, dither_state.

Defect or expected property: expected mp3 head trims are deterministic.
Encoder delay / gapless values come from the Xing/Info (LAME) tag parsed in
libavformat/mp3dec.c:174-189 and are fixed per stream; they explain fixed
trims, not variation. 1ns-74 saw 34 samples in [158,191] differ between
identical decodes (4 fresh opens, 4 distinct digests, 11-34 samples), while
ffmpeg CLI decoded the same file twice with identical digests.

Answer line: no, not an expected mp3 property; defect-class or harness-level.
Exact field: cannot tell from source alone (no uninitialised first-frame
field found; the CLI control points outside the decoder core).

8.x vs n7.1: no difference found on the path read. n8.1
mpegaudiodec_template.c:1631-1634 is the same mp_flush body (av_cold added),
caps identical (mpegaudiodec_float.c:85 ff.), same dither plumbing
(:92, :1548, :1634).

secret scan: clean
