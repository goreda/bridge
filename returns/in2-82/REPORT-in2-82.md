# in2-82 fix for in2-79 F2: converter input accounting when the converted output is empty
Bridge last read 2026-12-08 23:44 UTC (tip 13f7c65f). Swift 6.0.3 Linux, Swift 6 and 5 modes. macOS NOT_RUN. Base: snapshots/2ddfc14e L3SampleConvert.swift (sha in in2-79 INPUT-SHA256S.txt). This is not a G-017 decoder fix.

## (a) Patch (before/ and after/ hold whole files; FIXES.diff, 6 added lines)
In convert(), the branch `guard outSamples > 0, let data = outData else { return ([], 0) }` (L3SampleConvert.swift:66-68) now adds nb_samples to inputSamples and inputSamplesByRate[sample_rate] first, when nb_samples > 0, then returns ([], 0) as before.
Judgment calls, flagged:
- convertedFrames is NOT incremented for an empty output (unchanged: it counts frames that produced bytes).
- The failure branch at :71-74 (output refused by maxFrameBytes) is NOT changed: that is in2-79 F4, outside this card and unreachable with the product bound of 1 MiB.
- No change to outputSamples, drain(), reinit or seek behaviour.
- The accounting block at :75-79 is untouched, so frames with output are counted exactly as before.

## (d) Patch application, EXECUTED
patch forward on before/L3SampleConvert.swift: result cmp-equal to after/L3SampleConvert.swift. patch -R on the result: cmp-equal to before/. Swift 6 and Swift 5 builds both compile.

## (b) Rerun of the in2-79 probe set (111 rows), EXECUTED, before and after, Swift 6 and 5
- Before output is byte-identical to the in2-79 return (probes-swift6.txt).
- Swift 6 vs Swift 5: identical, before and after.
- Rows that change: exactly two.
  V05 (one 10-sample frame at 48 kHz, zero output): in 0 -> 10, byRate [] -> [48000: 10].
  V06 (4 frames of 10 at 48 kHz, then drain): in 10 -> 40, byRate 48000: 10 -> 40; witness "expected 9.2, out 36, diff +26.8" -> "expected 36.8, out 36, diff -0.8". The remaining -0.8 sample is the model's floor rounding on the drained total, not an accounting gap.
- Rows V13 and V22 as named in the card: unchanged. V13 is the maxFrameBytes failure path (excluded above). V22 (100000 frames at 48 kHz) has no empty-output frame after the first, whose output is non-empty in the model, so nothing to count. All other 107 rows unchanged.

## (c) What the invented model can and cannot show
Model (src/CFFmpegStub.swift, written by me from the public shim.h text): a constant 32-input-sample delay and a rate-ratio output count. The shim control flow (open, close, convert, reinit, drain) is ported line by line; the resampler is not.
It CAN show: that the Swift accounting now counts every input frame the resampler consumed when the output is empty, and that sums line up with the drained total to within the model's rounding.
It CANNOT show: how often libswresample returns zero samples for a real frame, how large its start-up delay is for real rates, or real tail sizes. libswresample: NOT_RUN (prerequisite: FFmpeg dev headers and libs for Linux; none on this box). The size of the real effect of F2 (report numbers only, not audio) is therefore unknown.

## Files
FIXES.diff, before/, after/, out/probes-{before,after}-swift{6,5}.{raw,txt}, probes79.swift, src/ (stub, real extracts), SHA256SUMS.
