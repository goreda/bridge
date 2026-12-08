# REPORT 1ns-107: seek path between avcodec_receive_frame and delivered bytes. Read-only. Base: bridge main c8af183c; FAD = snapshots/2ddfc14e GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift, L3SC = same package L3SampleConvert.swift. Swift NOT_RUN; all claims are source reads of public snapshots.

## (a) Trace, converted path (m1Converter != nil), file:line
Seek entry: av_seek_frame FAD:616; the converted path REPLACES the codec context fresh (condition m1Converter != nil FAD:598, swap :618-622; the avcodec_flush_buffers at :617 runs on the OLD context; non-converted path keeps the codec, flush only); seek resets m1TailDrained/m1OutputCursor/m1InputCursor FAD:630 and re-arms landingTarget = the requested time FAD:637.
Packet feed: pre-origin packets (pts < headFloorTicks) are dropped on EVERY read FAD:859 (floor computed once at open FAD:513-515, declared :557).
Decode loop: avcodec_receive_frame FAD:693. Converted branch: input-cursor continuity check FAD:705-708 (expected vs actual pts; a mismatch is counted and a silence gap is inserted, filledInputGap :734); inputStart FAD:739; m1InputCursor advanced by nb_samples FAD:740; on the first post-seek frame (m1OutputCursor == nil, FAD:742) the converter delay is read, FAD:746 `converter.currentInputDelay(inputRate:)`, and the output anchor is set FAD:750 m1OutputCursor = inputStart - delay. Samples flow through L3SC.convert (L3SC:57-76, gorav_l3_swr_convert) into emitConvertedChunk FAD:657-672: m1OutputCursor advanced by chunk samples FAD:659, trim to landingTarget FAD:663-670, the delivered event carries trimmedSamples/firstSample/gapFromTarget FAD:670-671 and landingTarget is consumed FAD:672.
Non-converted branch: SKIP_SAMPLES side data is a hard failure FAD:792-794; trim to landingTarget FAD:798-808 with the same firstSample/gapFromTarget fields.
EOF: converter tail drain FAD:822-830 via L3SC.drain (L3SC:104-111, emits the resampler delay tail after the last frame); m1TailDrained fences it FAD:830.
L3SC internals: currentInputDelay L3SC:34-39 wraps gorav_l3_swr_delay; the comment at L3SC:36-37 states a FRESH context's delay is exactly zero (not an unavailable old phase). resetForSeek L3SC:92 re-initializes the context (delay tail gone, per-format state clean). reinitCount L3SC:29 documents that a mid-stream reinit drains the old configuration's delay tail into the next output, never drops it. Fixed output format 44100/2ch L3SC:12-13.

## (b) Per item: reset / kept / recomputed on seek, and could it make pass 2 differ in CONTENT with the same shape
- codec context: converted path REPLACED fresh (FAD:598,:618-622); non-converted KEPT + flushed (:617). Kept+flushed can differ only where decoder noise state survives flush - per in2-71's measurements that is AAC (PNS random_state); ac3/eac3/mp3 are bit-exact at the library. YES for aac; no for the three.
- m1Converter: REPLACED fresh on each seek. A fresh converter's delay is exactly zero (L3SC:36-37), so the delay VALUE read at FAD:746 is 0 both on open and after seek - deterministic, cannot itself differ. NO by itself.
- m1OutputCursor anchor FAD:750: RESET (:630) then RECOMPUTED as inputStart - delay; inputStart is the first decoded frame's pts (FAD:739). If the landing frame differs, the whole output timeline anchors elsewhere while the PCM stream keeps the same shape. YES (via inputStart).
- m1InputCursor / gap fill FAD:705-740: RESET then recomputed from the first frame; an expected-vs-actual mismatch on the first post-seek frame inserts a silence gap. YES (a spurious gap is inserted content).
- landingTarget trim FAD:637,:663-670,:798-808: RE-ARMED per seek; the trim count depends on the first frame's pts. If the landing differs, trim differs and content shifts with identical shape. YES.
- firstSample/gapFromTarget FAD:670-671: computed from the trimmed output; a REPORT of the above, not a cause. NO.
- headFloorTicks FAD:513-515,:557,:859: KEPT from open, applied identically on every read; symmetric by design (W073 D3 comment FAD:508-514: open and seek(0) must deliver the same bytes). It can only drop, never restore, so it cannot manufacture the returning head; a floor arithmetic slip could remove content, but the floor value is fixed. NO (unless the floor itself is miscomputed at open).
- tail drain FAD:822-830 / m1TailDrained: RESET; drains the fresh converter's tail; deterministic given the same feed; touches the EOF tail, not the head. NO for head divergence.
- AVFormatContext (demuxer): KEPT across the seek; per in2-71's ffmpeg read, container start-skip is armed on open (demux.c:1545-1547) and cleared on seek (seek.c:742), so the PACKET STREAM feeding everything above differs on pass 2. YES - the upstream cause that feeds the trim/cursor machinery.
- SKIP_SAMPLES hard fail FAD:792-794: a refusal, not state. NO.

## (c) Ranked candidates with capture points for team 2 (log points only, no code)
1. Demuxer packet stream after av_seek_frame (container start-skip cleared on seek, in2-71's seek.c:742 / demux.c:1545-1547). Capture: pts/dts/duration/side-data kinds of the first 5 packets at each avcodec_send_packet, open run vs seek(0) run. A difference here explains everything downstream.
2. Landing frame: pts/nb_samples of the FIRST avcodec_receive_frame output (FAD:693) both runs; this sets inputStart (FAD:739) and therefore the trim count and the output anchor.
3. Trim decision: the AudioPCMTiming on the FIRST delivered event both runs (trimmedSamples, firstSample, gapFromTarget, FAD:670-671). Same shape + shifted firstSample = landing/trim; same firstSample + different bytes = converter.
4. Output anchor and delay: log inputStart, the delay value read at FAD:746, and the resulting m1OutputCursor (FAD:750) on the first converted frame both runs; expect delay 0 and equal anchors if candidates 1-2 are clean.
5. headFloor drops: pts of every packet dropped at FAD:859 plus the floor value (FAD:513) both runs; expect identical lists.
6. Converter freshness: reinitCount (L3SC:29) and seekCount (L3SC:44) before the first convert both runs; verifies the post-seek converter is fresh like the open one (in2-71's candidate 2 test).
7. Tail drain: drain chunk sizes at EOF (FAD:822-830); lowest rank, touches the tail not the head.
Order rationale: for mp3/ac3/eac3 the decoder output is bit-exact after flush (in2-71), so the divergence must enter at or before the packet stream (1) or in the adapter's own anchoring/trim (2-4); 5-7 exclude the symmetric mechanisms.

## (d)
Nothing here touches or reveals the private tree; every citation is a public snapshot file.

Swift and macOS NOT_RUN (prerequisite: a Swift run before any behavior claim is treated as executed).
