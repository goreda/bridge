# 1ns-159 Mac run sheet: G-017 runbook steps 1-9. Revision of 1ns-153 per in2-128. Lab: 1ns.
Plan card. Nothing run here (product decoder NOT_RUN, no Mac on this box). Text only, no audio, no decoder fix.
Legend: [PC] = reads product code (static, instrument or confirm the line); [PD] = needs the product decoder running on the Mac.
Names: FAD = FFmpegSoftwareAudioDecoder.swift, L3SC = L3SampleConvert.swift; line numbers are from the PUBLIC snapshot 2ddfc14e. Map names and lines onto the product tree before capturing (1ns-109 header).
File set (1ns-109 (a), 10-12 files, no audio shipped): mp3 encoder-written mkv + raw .mp3; ac3 encoder-written mkv + raw .ac3 (eac3 optional, same class); opus ogg + mkv stream-copied from that ogg; aac m4a + encoder-written mka; one 6 s encoder-written mkv pair (mp3, ac3). Build with the 1ns-141 commands (ffmpeg CLI, 44100 Hz stereo sine, one encode per file, stream-copy remuxes with -c copy). Record per file: container, codec, encoder string, ffprobe initial_padding, first-packet pts, duration. Expectations per file = 1ns-141 manifest init_pad and first pts; Cue counts per 1ns-147/1ns-150.
Scope: every seek in this sheet is seek(0). Seeks to t > 0 stay out of scope (in2-73 NOT_RUN), in every step.
Save layout (same as in2-102): one plain-text file per step under returns-from-mac/; record the macOS and Xcode versions once in returns-from-mac/environment.txt. Pack as one tgz only when sending to the bridge.
How to capture: needs the product tree. The cited returns define what to record, not where the print goes; adding the log lines or hooks in the product decoder is a product-tree instrumentation decision (measurement, not a decoder fix). How to drive "open + seek(0)" (app, test harness, or debugger) is likewise a product-tree decision.
Private state (steps 4 and 7): needs the product tree. Whether reinitCount, seekCount, instance identity and currentInputDelay are readable without an added log line depends on their access level in the product tree; not decidable from the public snapshot.
Line map: if a cited line number moved in the product tree, record g017-linemap.txt, one line per capture point: "<point> <public ref> -> <product file>:<line>" (example shape: "P1 send FAD:872 -> FFmpegSoftwareAudioDecoder.swift:901").

## Step 1: version triples [PC] (any OS, run it first)
Record the bundled libavcodec/libavformat/libavutil version triples from the product's headers or build manifest. Save: g017-step1-versions.txt. Needed to read rows 3 and 22 (ac3 flush exists only in n8.1, ac3dec.c:149-157; aac PNS survives flush either way). The public LATEST/gorav snapshot carries only runtime version accessors, so this step needs the product tree (1ns-149; snapshot read EXECUTED there).

## Step 2: P1 packet stream, both passes [PC+PD]
[PC] FAD:843 (av_read_frame), FAD:872 (avcodec_send_packet), seek call FAD:585, referenceOrigin read FAD:592-593.
[PD] Run open + seek(0) per file. Capture per pass: pts, dts, duration, size, side-data kinds of the first 5 packets; the seek call's ticks and flags; the referenceOrigin value.
Save: g017-step2-p1-<file>.txt. Settles rows 8, 10, 16, 17, 21; first gate of 23. If P1 differs from the 1ns-141 expectation, STOP: the class is the packet stream.

## Step 3: P5 head floor [PC+PD]
[PC] FAD:513-515 (floor set at open), :557 (declaration), :859 (drop).
[PD] Capture: headFloorTicks value and the pts of every dropped packet, both passes, per file.
Save: g017-step3-floor-<file>.txt. Settles rows 18, 19 (with step 2's referenceOrigin).

## Step 4: P6 converter and codec freshness [PC+PD]
[PC] L3SC:29 (reinitCount), :44 (seekCount), gate FAD:598, replacement FAD:617-622 and :629.
[PD] Capture: reinitCount and seekCount before the first convert of each pass; converter and codec instance identity across the seek; which path ran (m1Converter != nil). Counters and identity are private state; see the private-state note above.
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
[PD] Capture: delay value, inputStart, m1OutputCursor, filledInputGap on the first frame of each pass, per file. currentInputDelay is private state; see the note above.
Save: g017-step7-anchor-<file>.txt. Supports rows 2, 20.

## Step 8: P7 tail drain [PC+PD]
[PC] FAD:822-830 (L3SC:104-111).
[PD] Capture: drained chunk count and sizes at EOF, both passes, per file.
Save: g017-step8-drain-<file>.txt. No open claim; lowest rank.

## Step 9: first-differing-sample report + control [PD]
[PD] Whole-session PCM per file, both passes. Log shape (in2-73, via 1ns-109 (d)), per file: pass1/pass2 sample counts; first differing sample index (None if identical); count of differing samples; max abs diff in LSB (largest absolute sample difference); steady-state shift in samples (n for a pure head insertion); first frame pts of each pass; first two packets (pts, dts, dur, size, side data) of each pass; classification.
Classification (1ns-109 (e)): ID = pass 2 PCM identical to pass 1; H+n = pass 2 equals pass 1 with n extra head samples; DIFF = any other difference.
Control: one "seek+newctx" line per file: repeat pass 2 with a fresh decoder context; on the non-converted path record that it does not replace.
Save: g017-step9-diff-<file>.txt plus g017-step9-control-<file>.txt. Settles row 23 outright; re-measures rows 1, 6.

## What to send back to the bridge
One tgz of returns-from-mac/: environment.txt, g017-linemap.txt, g017-step1-versions.txt, every g017-stepN-*.txt, plus a one-page g017-summary.txt mapping each row below to measured/contradicted with the file and line of the evidence.
Row coverage of this sheet: settles rows 1, 2, 3, 4, 8, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23; supports rows 2 and 20 (step 7); re-measures rows 1 and 6 (step 9). Rows 5, 7, 12, 13 are superseded (register only), row 9 is a citation fix, row 11 was measured publicly by in2-78, row 14 is untestable by construction (RUNBOOK-1ns-126 "Claims needing no measurement"): no step covers them and none should.
No audio files, no PCM dumps as audio (numbers only), no product source copies beyond the line map. Run steps in order; the first capture point that differs from the 1ns-141 expectation names the class (P1 packet stream, P2/P3 adapter anchoring, converter), per 1ns-109 (c) and (e).
NOT_RUN (this card): every step above; this is the sheet only. EXECUTED (this card): the reads of 1ns-153, in2-128, 1ns-149, 1ns-109 and RUNBOOK-1ns-126 behind this revision.
