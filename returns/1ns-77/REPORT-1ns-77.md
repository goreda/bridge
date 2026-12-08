# 1ns-77: opus pre-skip and seek(0) at FFmpeg n7.1 (card G-071a)
EXECUTED. n7.1 tarball from codeload.github.com/FFmpeg/FFmpeg (tag n7.1).
libavcodec/opusdec.c does not exist at n7.1 (decoder split into
libavcodec/opus/; tar listing checked); files read: opus/parse.c, decode.c,
avcodec.c, oggdec.c, oggparseopus.c. No gorav tree/code. Swift/macOS NOT_RUN.

Where pre-skip is applied (n7.1, lines via grep -n):
- oggparseopus.c:61-63: `priv->pre_skip = AV_RL16(packet + 10);`
  `st->codecpar->initial_padding = priv->pre_skip;`
  `os->start_trimming = priv->pre_skip;`
- oggdec.c:867-876: first packet carries AV_PKT_DATA_SKIP_SAMPLES side data,
  then `os->start_trimming = 0;`
- opus/parse.c:334-336: `avctx->delay = AV_RL16(extradata + 10);`
  `if (avctx->internal) avctx->internal->skip_samples = avctx->delay;`
- decode.c:325-326 (skip_samples set from packet side data), :349-381
  (samples dropped from decoded frames, counter runs to 0). Once, at start.

Seek(0) + avcodec_flush_buffers: neither reset nor re-apply. avcodec.c:365
avcodec_flush_buffers -> decode.c:2275 ff_decode_flush_buffers (full body
read: packet unrefs, pts reset, bsf flush, draining clears) never touches
skip_samples; it stays 0 once the first decode consumed it. The ogg reset
path zeroes os->start_trimming (oggdec.c:181-182, :239-240) and only
oggparseopus.c:63 (header parse) sets it, so a seek re-emits no skip side
data. Pre-skip is NOT re-applied after seek(0)+flush.

Answer line: yes for the mechanism (n7.1 does not re-apply pre-skip after
seek(0)+flush, so priming samples are delivered on re-decode); cannot tell
from source alone for the exact count: 1ns-74 (FFmpeg 8.x, libavcodec 62.28)
measured initial 299008 vs seek0 299584 s16 values, delta 576 = 288 per
channel at 48 kHz, but the file's OpusHead pre-skip is 312 (ffprobe
initial_padding=312, EXECUTED); 288 != 312.

8.x: post-seek path identical (n8.1 also fetched: ff_decode_flush_buffers
decode.c:2308 unchanged; oggdec.c:185/:246/:877-885 and oggparseopus.c:61-63
same). Initial-decode path differs: n8.1 dropped the decoder-side seeding
(opus/parse.c:323 sets avctx->delay only; grep -rn skip_samples
libavcodec/opus/ at n8.1: 0 hits), so 8.x relies solely on demuxer side
data; for ogg both supply it, 1ns-74's initial decode unaffected.

secret scan: clean
