# REPORT 1ns-104: G-017 seek(0) root-cause reading of the public adapter. Read-only text-level; NOT_RUN for everything not executed (reads and greps are EXECUTED). Base: bridge main e355780c; snapshot 2ddfc14e GorAVFFmpegAdapter; ffmpeg source /tmp/rt83/src, RELEASE 7.1. in2-71 not read (held). Card sha256 cf411d4fa4b940d4 (matches). FAD = FFmpegSoftwareAudioDecoder.swift.

## (a) Seek path: recreated vs persisting (FAD.swift, 2ddfc14e)
Trace: seekDescriptor :571-577 (pure read); seek :579-639; guards :582-589; target ticks :591-594.
RECREATED on a seek (converted path, m1Converter != nil):
- Codec context: a FRESH AVCodecContext is alloc'd and opened BEFORE the demux mutation (:597-612), the old one gets avcodec_flush_buffers (:617) and is freed, the fresh one installed (:618-622). Comment :595-597: "FFmpeg AAC flush clears overlap but intentionally retains its noise-generator state. A new codec gives repeat seeks the same initial decoder state".
- Resampler: m1Converter = L3SampleConverter() fresh (:629), lazy init on the first post-seek frame.
- Buffers and cursors: packet/frame unref (:623-624), packetPending/pendingOpened/lastTiming cleared (:625), m1OutputCursor/m1InputCursor/m1TailDrained cleared (:630), landingTarget = common (:638), revision += 1 (:631).
PERSISTS across a seek:
- The AVFormatContext (fmt) itself: av_seek_frame mutates it in place (:616); the demuxer object, its start_time and its Cues index carry over.
- On the NON-converted path the codec context persists with only avcodec_flush_buffers (:617); the fresh-codec branch is conditional on m1Converter (:598).
- headFloorTicks (:557; used at :859-866 to drop pre-origin head packets; the comment there says seek(0) BACKWARD skips these demuxer-side so open must too, D3 == D1), descriptor/audioIndex, nextHandle, feedState.
Trim: bound-mode trim to landingTarget at :798-809 (unconsumed SKIP_SAMPLES side data is a hard fail :792-794); converted-path trim in emitConvertedChunk :654-676. Drain: EOF flush send :846-847.

## (b) Decoder-side state: flush keeps vs new context clears (FFmpeg 7.1 source, EXECUTED reads; behaviour NOT_RUN)
- aac: libavcodec/aac/aacdec.c flush :525-541 zeroes only ch[].saved (the IMDCT overlap history) and resets USAC state; it RETAINS ac->random_state (:1230, the PNS noise generator state). A new context re-seeds it. This is exactly what the adapter comment :595-597 says.
- mp3: libavcodec/mpegaudiodec_template.c mp_flush :1624-1630 clears synth_buf, mdct_buf, last_buf_size (the bit reservoir) and dither_state; decoder-side, flush is effectively a fresh context. MP3 priming knowledge is demuxer-side (libavformat mp3/Xing), not decoder state.
- opus: libavcodec/opus/dec.c opus_decode_flush :632-650 clears the packet state, delayed_samples, drains the celt_delay and sync_buffer fifos, closes the swr resampler, flushes SILK and CELT. Retains only parsed-stream config. Decoder-side ~fresh.
- ac3: libavcodec/ac3dec.c registers NO .flush callback (grep), so avcodec_flush_buffers runs only the generic clear; AC3DecodeContext keeps delay[channels][AC3_BLOCK_SIZE=256] (ac3dec.h:247, the overlap-add delay added to the next block) and prev_output_mode/prev_bit_rate (ac3dec.h:170-172). A new context zeroes delay.
- eac3: libavcodec/eac3dec.c likewise has NO .flush (grep); same AC3DecodeContext delay retention (shared header).

## (c) Ranked candidate causes for "same shape, different content" (NOT_RUN; each with confirm/kill on the product)
1. Demuxer asymmetry: after av_seek_frame(0, BACKWARD) the first packets delivered (and their trim side data: mkv DiscardPadding, mp3 priming, opus pre-skip) differ from a fresh avformat_open, while the codec IS fresh on the converted path. My 1ns-102 open-context measurement reproduced exactly this shape on the CLI/PyAV lane: mp3 +1105-frame, opus +312, ac3/eac3 +256 untrimmed heads with bit-identical content after. CONFIRM: dump the first 5 packets' pts/dts/side-data on open vs after seek(0) in the product. KILL: identical dumps.
2. headFloorTicks carries over (:557, :859-866): the floor was computed on the first decode; if mkv start_time or the seek landing shifts which packets are pre-origin, open and seek drop different packets. CONFIRM: log headFloorTicks and the dropped pts on both runs. KILL: same drops.
3. SKIP_SAMPLES divergence: bound path hard-fails on unconsumed SKIP_SAMPLES (:792-794); if post-seek packets carry discard side data that open did not (or vice versa), the trim surface changes (or fails). CONFIRM: packet side-data dump as in 1. KILL: identical.
4. Landing/trim rounding: landingTarget from floorTicks (:591-594) against the first post-seek frame pts can trim at a different sample than the open-path headFloor. CONFIRM: log AudioPCMTiming.gapFromTarget on both runs. KILL: 0 on both.
5. AAC PNS noise state (aacdec.c:1230 vs :525-541): only if the product ever decodes aac on the NON-converted path (codec persists, flush keeps random_state). On the converted path the codec is replaced and this is killed by construction. CONFIRM: show aac takes the non-converted path. KILL: it takes the converted path.

## (d) What the 2ddfc14e snapshot cannot show (NOT_RUN)
Whether team 2's matroska files were even admitted to this decoder (audio-only admission in the public L3Admission table refuses audio-only m4a/mp3/ogg; mkv admission is not visible here); which path (converted vs not) the product took per codec; the private session/coordinator composition (L3AVCoordinator.seekBoth :90 is the public seam, the private producer is not here); the product's actual ffmpeg version/patches (my 7.1 reads may not match its build); and whether the observed difference is born in this decoder or downstream (mixer, resampler, player). The private tree decides; this reading only ranks where to look.
