# TEAM2-CAPTURE-PLAN: locate the seek(0) difference on the product decoder. Plan only, no fix, no code, no audio. Written against the PUBLIC snapshot 2ddfc14e (GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift = FAD, L3SampleConvert.swift = L3SC); team 2 maps these names onto the product tree. Capture-point order follows returns/1ns-107 (c). Measurements to compare against: returns/in2-71, in2-73, 1ns-102. Swift NOT_RUN; every line reference is a public-snapshot read.

## (a) Minimum test files (codec x container, generation described, no audio shipped)
Per codec, the smallest set that separates file-carried state from decoder state (initial_padding from in2-73 in parentheses):
1. mp3: encoder-written mkv (init_pad 1105) + raw .mp3 (init_pad 0).
2. ac3: encoder-written mkv (256) + raw .ac3 (0). eac3 optional, same class as ac3.
3. opus: ogg (312) + mkv stream-copied from that ogg (stays 312) - opus has no raw no-padding form.
4. aac: m4a (0, PNS class per in2-71) + encoder-written mka (1024).
5. One 6 s encoder-written mkv pair (mp3, ac3) to cover the length-dependent landing (in2-73: 6 s seek(0) lands on the SECOND packet; 3 s lands on the first).
Generation (describe, do not ship): ffmpeg CLI, sine or sine+noise source at 44100 Hz stereo, one encode per file; raw files encoded directly; stream-copy remuxes with -c copy. Record per file: container, codec, encoder string, ffprobe initial_padding, first-packet pts, duration. Total 10-12 files. Signal content is irrelevant to the classes; a fixed sine keeps diffs readable.

## (b) Capture points, in 1ns-107 (c) order, exact public file:line, value to log
Run each file twice in one session: pass 1 from open, then seek(0), pass 2. Log per pass:
P1 packet stream: at FAD:872 (avcodec_send_packet) and FAD:843 (av_read_frame): pts, dts, duration, size, and side-data kinds of the first 5 packets.
P2 landing frame: at FAD:693 (avcodec_receive_frame), first frame only: pts, nb_samples, side-data kinds (FAD:792-794 refuses SKIP_SAMPLES on the non-converted path, so noting its presence costs nothing).
P3 first delivered event: the AudioPCMTiming fields produced at FAD:670-671 inside emitConvertedChunk (FAD:657-672): trimmedSamples, firstSample, seekTarget, gapFromTarget; plus the delivered byte count of the first chunk.
P4 output anchor: at FAD:746-750: the delay value read from converter.currentInputDelay, inputStart, and the computed m1OutputCursor; also filledInputGap (FAD:705-740) if a silence gap was inserted on the first frame.
P5 head floor: the headFloorTicks value (set at open, FAD:513-515, declared :557) and the pts of every packet dropped at FAD:859, both passes.
P6 converter freshness: L3SC:29 reinitCount and L3SC:44 seekCount before the first convert of each pass; whether the converter instance is the same object across the seek (the converted path should install a fresh one per seek; FAD:598 gate).
P7 tail drain: at FAD:822-830 (L3SC:104-111): drained chunk count and sizes at EOF, both passes.

## (c) Decision table per point (equal vs different, pass 2 vs pass 1)
P1 equal: packet stream reproduced -> demuxer class excluded. P1 different (missing first packet, different pts, missing skip side data): PACKET STREAM class; stop here, the rest is downstream.
P2 equal: same landing frame. P2 different (pts shifted, first packet of the file absent as in the 6 s mkv case): LANDING difference; expect shifted trim downstream; this is the packet-stream class showing at frame level.
P3 equal: adapter anchoring reproduced. P3 different with firstSample shifted but bytes after the shift identical: ADAPTER ANCHORING class (trim count or anchor moved). P3 same firstSample but different bytes: CONVERTER class.
P4: delay should be 0 on a fresh converter (L3SC:36-37) and equal across passes; a nonzero or unequal delay, or an unexpected filledInputGap, points at converter state or the input-cursor gap fill (FAD:705-740).
P5: floor value and drop list must be identical across passes (W073 D3, FAD:508-514); a difference means the floor arithmetic depends on pass state it should not see.
P6: reinitCount/seekCount and instance identity tell whether the per-seek fresh codec and converter (FAD:598,:618-622,:629) actually happen in the product build; a KEPT codec on the converted path predicts the in2-73 same-context head (init_pad extra samples).
P7: drain sizes equal expected; a difference affects only the tail, rank lowest.

## (d) First-differing-sample report (record per file, per pass pair)
Adopt the in2-73 log shape so tables compare directly: pass1 vs pass2 sample counts; first differing sample index (None if identical); count of differing samples; max abs difference in LSB; steady-state shift in samples (n for a pure head insertion); first frame pts of each pass; first two packets (pts, dts, dur, size, side data) of each pass; classification ID / H+n / DIFF. Report per file and per capture point P1-P7 above, plus the single line "seek+newctx" control: repeat pass 2 with a fresh decoder context (the converted path already does this; on the non-converted path record that it does not).

## (e) Class separation and the initial_padding finding
The three classes are separated by the FIRST point that differs: P1 -> packet stream (container/landing; expected shape: missing first packet or different side data); P1 equal but P2/P3 shifted -> adapter anchoring (landing frame, trim count, output anchor); P1-P3 equal but bytes differ -> converter (freshness, delay, gap fill). initial_padding (in2-73): every expectation must be stated per file against its recorded init_pad: on a same-context seek, library behaviour is H+init_pad for init_pad > 0 files and ID for init_pad 0 files. The product converted path installs a fresh codec context per seek (FAD:598,:618-622), so the PLAN's expectation there is ID for every file, including init_pad > 0; observing H+init_pad on the converted path means the fresh install did not happen (check P6). On the non-converted path (codec kept, flush only) the expectation is the library behaviour: H+init_pad, plus AAC PNS DIFF (in2-71) and the 6 s landing DIFF (in2-73); observing those is library-conformant, not a product bug. Seeks to t > 0 are out of scope (in2-73 NOT_RUN). The 1ns-80 product measurement is the first run of this plan; no decoder fix is cut before it (parent 2026-12-09 item 15).

## What is unknown (NOT_RUN)
Whether the product build's converted path truly replaces the codec per seek at runtime (plan reads the public source only); whether the product tree's line layout matches 2ddfc14e (team 2 maps names); matroska cue placement behind the 6 s landing (in2-73 hypothesis); packet side data after seek on raw mp3/ac3 (PyAV cannot read it, in2-73 (d)); seeks to t > 0.
