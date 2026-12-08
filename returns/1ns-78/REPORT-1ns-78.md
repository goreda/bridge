# 1ns-78: AAC decoder state after avcodec_flush_buffers (card G-071b)
EXECUTED. n7.1 tarball (codeload.github.com/FFmpeg/FFmpeg tag n7.1). At n7.1
there is no libavcodec/aacdec.c; the decoder is libavcodec/aac/. Files read:
aac/aacdec.c, aac/aacdec.h, aacsbr.c/h, aac_defines.h. No gorav tree/code.
Swift/macOS NOT_RUN.

Flush call path: avcodec.c:365 avcodec_flush_buffers -> ff_decode_flush_buffers,
then avcodec.c:392-394 (no frame threading -> ffcodec(avctx->codec)->flush);
AAC registers it at aac/aacdec.c:2549 and :2572 (.flush = flush).

Flush resets (aac/aacdec.c:525-543): only che->ch[j].saved, the IMDCT overlap
/ previous-frame data, for every channel element (:535 memset), plus
ff_aac_usac_reset_state on oc[1] (:541, USAC path only).

Survives flush (no reset call in the function body):
- SBR and PS state: per-element `} sbr;` at aac/aacdec.h:325 (AACSBRContext
  also owns the PS context); never touched by flush.
- Predictor state pointers: aac/aacdec.h:223-224 (predictor_state).
- Output configuration oc[0]/oc[1], MPEG-4 header state, DSP contexts.

Profile of the 1ns-74 stream: AAC-LC. Evidence: 1ns-74 EXECUTED-LOG encode
line `ffmpeg ... -c:a aac -b:a 128k gen_aac.m4a`; ffprobe on that file:
`profile=LC` (EXECUTED this run). For LC the surviving states are inert:
SBR/PS engage only on SBR payloads (none in LC), and prediction is rejected
for LC (aacdec.c:1374-1377 reads predictor_present; :1385 "Prediction is not
allowed in AAC-LC"; short windows force 0 at :1345).

Answer: when carried state is not reset, head frames are computed from stale
overlap/predictor/SBR history and output re-converges as new frames overwrite
it, so differences sit at the head; that is the general mechanism. For the
1ns-74 LC stream it cannot explain the observation: the only active carried
state (saved[]) is zeroed by flush, and 1ns-74 variants A (no explicit flush)
and B (flush) gave identical digests, so the [0, 69127] difference does not
depend on flushing at all. The cause sits outside the files read (demuxer
seek/edit-list handling or harness); cannot tell from these files.
8.x vs n7.1: no difference on the path read. n8.1 aac/aacdec.c:556-573 is the
same flush; n8.1 avcodec.c:408-410 the same codec->flush call; n8.1 adds
aacdec_usac_mps212.c/h (USAC-only, off the LC path).

secret scan: clean
