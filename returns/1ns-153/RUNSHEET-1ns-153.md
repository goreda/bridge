# 1ns-153 Mac run sheet: G-017 runbook steps 2-9. Lab: 1ns.
Plan card. Nothing run here (product decoder NOT_RUN, no Mac on this box). Text only, no audio, no decoder fix.
Legend: [PC] = reads product code (static, instrument or confirm the line); [PD] = needs the product decoder running on the Mac. FAD = FFmpegSoftwareAudioDecoder.swift, L3SC = L3SampleConvert.swift (map names per 1ns-109 header). File set = the 1ns-141 ten files, rebuilt on the Mac with the 1ns-141 commands; expectations per file = 1ns-141 manifest init_pad and first pts, Cue counts per 1ns-147/1ns-150.

## Before any step (once)
[PC] Step 1 first: record the bundled libavcodec/libavformat/libavutil version triples from the product's headers or build manifest. Save: g017-step1-versions.txt. Needed to read rows 3 and 22 (ac3 flush exists only in n8.1; aac PNS survives flush either way).
[PC] Confirm the capture lines exist at the cited numbers in your tree; if numbers moved, record the new line per capture point in g017-linemap.txt and use yours.

## Step 2: P1 packet stream, both passes [PC+PD]
[PC] FAD:843 (av_read_frame), FAD:872 (avcodec_send_packet), seek call FAD:585, referenceOrigin read FAD:592-593.
[PD] Run open + seek(0) per file. Capture per pass: pts, dts, duration, size, side-data kinds of the first 5 packets; the seek call's ticks and flags; the referenceOrigin value.
Save: g017-step2-p1-<file>.txt (10 files). Settles rows 8, 10, 16, 17, 21; first gate of 23. If P1 differs from the 1ns-141 expectation, STOP: the class is the packet stream.

## Step 3: P5 head floor [PC+PD]
[PC] FAD:513-515 (floor set at open), :557 (declaration), :859 (drop).
[PD] Capture: headFloorTicks value and the pts of every dropped packet, both passes, per file.
Save: g017-step3-floor-<file>.txt. Settles rows 18, 19 (with step 2's referenceOrigin).

## Step 4: P6 converter and codec freshness [PC+PD]
[PC] L3SC:29 (reinitCount), :44 (seekCount), gate FAD:598, replacement FAD:617-622 and :629.
[PD] Capture: reinitCount and seekCount before the first convert of each pass; converter and codec instance identity across the seek; which path ran (m1Converter != nil).
Save: g017-step4-fresh-<file>.txt. Settles rows 2, 20.

## Step 5: P2 landing frame [PC+PD]
[PC] FAD:693 (avcodec_receive_frame), SKIP_SAMPLES note FAD:792-794.
[PD] Capture: pts, nb_samples, side-data kinds of the first frame per pass, per file.
Save: g017-step5-frame-<file>.txt. Settles rows 1, 3, 4, 22.

## Step 6: P3 first delivered event [PC+PD]
[PC] FAD:670-671 inside emitConvertedChunk (:657-672).
[PD] Capture: trimmedSamples, firstSample, seekTarget, gapFromTarget, delivered byte count of the first chunk, both passes, per file.
Save: g017-step6-event-<file>.txt. Settles rows 15, 19.

## Step 7: P4 output anchor [PC+PD]
[PC] FAD:746-750 (currentInputDelay, inputStart, m1OutputCursor), :705-740 (filledInputGap).
[PD] Capture: delay value, inputStart, m1OutputCursor, filledInputGap on the first frame of each pass, per file.
Save: g017-step7-anchor-<file>.txt. Supports rows 2, 20.

## Step 8: P7 tail drain [PC+PD]
[PC] FAD:822-830 (L3SC:104-111).
[PD] Capture: drained chunk count and sizes at EOF, both passes, per file.
Save: g017-step8-drain-<file>.txt. No open claim; lowest rank.

## Step 9: first-differing-sample report + control [PD]
[PD] Whole-session PCM per file, both passes, in the in2-73 log shape (1ns-109 (d)): pass1/pass2 sample counts, first differing sample index, differing count, max abs diff LSB, steady-state shift, first frame pts per pass, first two packets per pass, classification ID / H+n / DIFF. Control: repeat pass 2 with a fresh decoder context; on the non-converted path record that it does not replace.
Save: g017-step9-diff-<file>.txt plus g017-step9-control-<file>.txt. Settles row 23 outright; re-measures rows 1, 6.

## What to send back to the bridge
One tgz: g017-linemap.txt, g017-step1-versions.txt, and every g017-stepN-*.txt, plus a one-page g017-summary.txt mapping each settled row (1, 2, 6, 8, 10, 15-23) to measured/contradicted with the file and line of the evidence. No audio files, no PCM dumps as audio (numbers only), no product source copies beyond the line map. Run steps in order; the first capture point that differs from the 1ns-141 expectation names the class (P1 packet stream, P2/P3 adapter anchoring, converter), per 1ns-109 (c) and (e). Seeks to t > 0 stay out of scope.
NOT_RUN (this card): everything above; this is the sheet only.
