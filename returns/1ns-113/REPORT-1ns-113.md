# REPORT 1ns-113: what target the public adapter passes to av_seek_frame on a seek to the origin. Read-only, text level. FAD = snapshots/2ddfc14e GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift; FSD = same package FFmpegSoftwareDecoder.swift; SC = GorAVNativeProbeKit/GorAVSeekContract.swift. in2-75's measured file facts (first packet pts, start_time 0, 1/1000 tb) are from returns/in2-75 logs.

## Every av_seek_frame call in the adapter (flags = 1 = AVSEEK_FLAG_BACKWARD at all four)
1. FAD:616 (the audio seek path, G-017 relevant): `av_seek_frame(fc, audioIndex, ticks, 1)` where ticks = `common.floorTicks(toTimebaseNumerator: d.audioTimebase.value, denominator: audioTimebase.timescale)` (FAD:593) and common = referenceOrigin + videoRelativeTarget (FAD:592, AudioMediaTime.add). Time base: the AUDIO STREAM's time_base (RationalTime(value: tb.num, timescale: tb.den), FAD:483-484), i.e. 1/1000 for matroska. referenceOrigin = the audio stream start_time (FAD:486) or, for a muxed mov-profile file, the VIDEO stream start_time (FAD:487-495); a pcm-only fallback sets it to 0 (FAD:499-501). floorTicks is exact 128-bit floor division on the rational (SC:147-165); for origin 0 the result is exactly 0.
2. FSD:419 (video seek): `av_seek_frame(fmt, videoStreamIndex, ticks, 1)`; ticks = RationalTime.checkedOriginSum(deltaTicks: delta, startTimeTicks: origin) (FSD:405; SC:222-225) in the VIDEO stream timebase (caller-supplied delta already in stream ticks).
3. FSD:1908 (software reopen resume): `av_seek_frame(fmtCtx, videoStreamIndex, resumePTS, 1)`; resumePTS is a stored stream pts, video timebase.
4. FSD:2760 (seconds-based path): `av_seek_frame(fmtCtx, videoStreamIndex, ts, 1)`; ts = Int64(seconds * tb.den / tb.num) with finiteness/range guards (FSD:2752-2759), video timebase; Double conversion, truncation toward zero.

## (a) Target value for a seek to 0 / to the origin
videoRelativeTarget = 0 (FAD:585 refuses negative targets), so common = referenceOrigin. For an encoder-written mkv (audio-only), referenceOrigin = audio stream start_time = 0 (in2-75's log headers: start_time=0), so ticks = 0 in the 1/1000 audio timebase, passed with BACKWARD. So the target reaching av_seek_frame is 0 (stream ms), not the first packet's pts.

## (b) Is that target at or below the first packet pts? NO (arithmetic)
First packet pts of an encoder-written mkv with initial_padding (in2-75): ac3/eac3 -5, mp3 -23, opus -7, aac -21, all in 1/1000. Target = 0. 0 > -5 (and > -23, -7, -21), so the target is ABOVE the first packet pts by exactly the CodecDelay-derived offset (5/23/7/21 ms). Per in2-75's measured rule ("to land on the first packet, seek to the first packet's own pts or any value at or below it"), the adapter's origin seek does NOT meet it; on a >= 2-Cue mkv the landing is the second packet (pts 27/1/14), on a 1-Cue mkv the first. Cannot tell from the public text whether the product tree's referenceOrigin differs (private tree NOT_READ, per the card).

## (c) Head-floor drop vs the landing packet (FAD:859-864)
headFloorTicks = referenceOrigin floor-converted to audio ticks (FAD:513-515) = 0 for these files. The drop at FAD:859-864 unrefs any packet with pts != NOPTS and pts < floorTicks, before send, on EVERY read; the comment (FAD:853-858) states the intent: "seek(0) BACKWARD landing skips exactly these demuxer-side, so open must too (D3 == D1)". So: a second-packet landing (pts 27/1/14 > 0) is KEPT - nothing more is lost to the floor after the seek; a first-packet landing (pts -5/-23/-7 < 0) is DROPPED, matching what the open path already did to that packet. Consequence for content: with floor 0 the delivered stream starts at the first nonnegative-pts packet on both open and seek(0), so the 1-Cue vs >= 2-Cue landing difference is absorbed by the floor for these codecs; what is NOT absorbed is anything the dropped first packet carried into the decoder at open on paths where the floor does not apply (floor is nil when referenceOrigin is nil, FAD:516) and any trim arithmetic keyed to landingTarget (FAD:637, :663-670) that assumed the landing equals the target. NOT_RUN: whether the product decoder's floor covers every priming shape.

## (d) What team 2 logs (order of returns/1ns-109)
P1 real target and packet stream: at FAD:592-593/616 log referenceOrigin, videoRelativeTarget, common, ticks, the audio timebase and flags, per seek; then the first 5 packets at FAD:843/:872 (pts, dts, dur, size, side-data kinds) per pass. This directly answers "what target reaches av_seek_frame" (expect ticks = 0) and which packet the demuxer lands on (expect pts 27/1/14 on >= 2-Cue mkv, first packet otherwise).
P2 landing frame: first avcodec_receive_frame output pts/nb_samples (FAD:693).
P3 first delivered AudioPCMTiming: trimmedSamples, firstSample, gapFromTarget (FAD:670-671).
P4 anchor: delay read and m1OutputCursor = inputStart - delay (FAD:746-750).
P5 floor: headFloorTicks value and the pts of every packet dropped at FAD:859-864, both passes - this shows whether the floor absorbs the landing difference (expect: first packet dropped whenever landed on; landing packet 27/1/14 kept).
P6 converter freshness: reinitCount/seekCount (L3SampleConvert.swift:29/:44) and instance identity across the seek.
P7 EOF drain sizes (FAD:822-830).
Decision: P1 ticks != expected or P5 drop list differs between passes -> the origin/floor arithmetic, not the decoder, explains the difference.

No code, nothing about the private tree; all citations are the public snapshot 2ddfc14e and returns/in2-75 logs. Swift NOT_RUN.
