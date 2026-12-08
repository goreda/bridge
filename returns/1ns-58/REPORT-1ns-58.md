# REPORT-1ns-58: pre_ms head-loss matrix, transient_restore_hd (hushu v8 rev4)

Measurement only. No fix, no src/ change, nothing listened to, no audio files produced.
Input: hushu-v8-bridge-rev4-6f3f932c.tgz, sha256 d3b536058ecd3a64d98a9fea8c0e1efcf0e5d878919a569cdd04b21c1f53f618 (verified). Built on Linux, g++ -O2 -std=c++17, 44.1 kHz mono.

## Plain reading
- Head loss exceeds 1 percent of bump energy (-20 dB) at pre_ms 7 and below, in all three classes (worst cell: ghost/medium -12.7 dB at 7 ms, deep -14.8 dB at 7 ms). At 8 ms the worst case is -23.4 dB (ghost, medium) and -26.4 dB (deep), under 1 percent. At 9 ms only ghost/medium lose anything (2 samples, -80.9 dB). From 10 ms up nothing is lost on this signal in any class.
- Package default is pre_ms=10. It is 3 ms (132 samples) above the last point over 1 percent (7 ms), 2 ms above the first point under 1 percent (8 ms), and 1 ms above the first zero-loss point except 9 ms ghost/medium (2 samples). The 5 ms grid point from the request is 5 ms below the default and loses 29 percent (-5.4 dB) in the worst hit.
- Mechanism seen in the data: lost samples = (t_on lag behind true onset) - pre + 88-sample ramp (2 ms). Measured t_on lag was 14..311 samples (0.3..7 ms). Worst lag 311 + ramp 88 = 399 samples; default pre is 441, so the margin on this signal is 42 samples (about 1 ms). Late detections beyond about 353 samples of lag would lose head at the default. Not tested with real hits, so the real lag spread is unknown.
- Block size 128, 441, 1024 gave identical per-hit results in every cell (0 of 504 per-hit rows differ). No block-dependent loss was found, including no whole-bump drop at pre_ms 40 (the k0<0 guard did not trigger on any hit in this signal).
- Peak difference: at pre_ms >= 10 a small constant difference remains for ghost and medium (max abs 0.000596, 1.4 and 1.2 percent of input peak). It is not head loss. The synthetic hit lasts 50 ms and the bump covers 28 ms at default hold/rel, so the peak window (onset-1500..onset+50 ms) includes tail the stage does not restore by design; deep hits peak at the onset and show 0. At 5 to 9 ms the larger numbers (up to 0.0068 abs, 6.8 percent of input peak for ghost at 5 ms) are the head loss.

## What was measured
Probe: probe_pre_ms_headloss.cpp. It drives the stage object directly (private made public only to read the applied weight wh_ per emitted sample), reference = hiss + hits, processed input = hiss only, so the correction d = bandpass(hit) and applied correction = w*d. hold_ms 8, rel_ms 10, band 2000..8000 Hz as in the package defaults.
- Signal: 8 s, hiss rms 0.01 (fixed LCG), one priming deep hit at sample 44160 (excluded from stats), then 8 test hits per class at base 88320 + 26496*k + offset, offsets 0,18,37,55,73,92,110,127 (hit start mod 128 equals the offset). Hit = 80 Hz decaying sine + decaying noise burst, 50 ms.
- Classes: set against the stage's own classifier (running max strength, deep within 8 dB, medium 8..16 dB, ghost below). Calibrated by scanning (log in calibration_notes.txt): deep = full amplitude; medium = low band x0.07, high band x0.3; ghost = low band x0, high band x0.3. Class actually assigned is in matrix_hits.csv (det_class: 0 ghost, 1 medium, 2 deep). Wrong-class count per cell is in matrix_all.csv (wrong_class_hits). Deep detections of test hits: all class 2. Medium and ghost runs: all 8 test hits detected as intended.
- Cells: pre_ms 5,10,15,20,25,30,40 x block 128,441,1024 x 3 classes = 63 cells, 8 hits each. Plus a supplementary 6,7,8,9 ms x 3 blocks x 3 classes (not in the requested list, added to locate the 1 percent point).
- Definitions: lost head samples = samples from true onset until applied weight first reaches 0.999 (undetected hit = whole 2205-sample hit). Lost head energy = sum over those samples of ((1-w)*d)^2, as dB of the energy of d in the first 18 ms after onset (fixed 18 ms bump window, so cells compare). 0 loss shown as -inf. Peak diff = |peak of output - peak of expected (hiss + d)| over onset-1500..onset+2205; fraction is over the peak of the input in that window. Cell values are worst case over the 8 hits.

## Table (block 441; blocks 128 and 1024 are identical, see matrix_all.csv for all 99 cells)
| class | block | pre_ms | hits | detected | hits lost head | worst lost samples | worst lost head energy (dB of bump) | max abs peak diff | max peak diff / input peak |
|---|---|---|---|---|---|---|---|---|---|
| ghost | 441 | 5 | 8 | 8 | 5 | 178 | -5.36 | 0.003067 | 0.0680 |
| ghost | 441 | 6 | 8 | 8 | 5 | 134 | -7.66 | 0.000705 | 0.0177 |
| ghost | 441 | 7 | 8 | 8 | 5 | 90 | -12.72 | 0.000596 | 0.0142 |
| ghost | 441 | 8 | 8 | 8 | 4 | 46 | -23.36 | 0.000596 | 0.0142 |
| ghost | 441 | 9 | 8 | 8 | 1 | 2 | -80.92 | 0.000596 | 0.0142 |
| ghost | 441 | 10 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| ghost | 441 | 15 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| ghost | 441 | 20 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| ghost | 441 | 25 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| ghost | 441 | 30 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| ghost | 441 | 40 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0142 |
| medium | 441 | 5 | 8 | 8 | 5 | 178 | -5.36 | 0.003067 | 0.0660 |
| medium | 441 | 6 | 8 | 8 | 5 | 134 | -7.66 | 0.000705 | 0.0159 |
| medium | 441 | 7 | 8 | 8 | 5 | 90 | -12.73 | 0.000596 | 0.0118 |
| medium | 441 | 8 | 8 | 8 | 4 | 46 | -23.38 | 0.000596 | 0.0118 |
| medium | 441 | 9 | 8 | 8 | 1 | 2 | -80.91 | 0.000596 | 0.0118 |
| medium | 441 | 10 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| medium | 441 | 15 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| medium | 441 | 20 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| medium | 441 | 25 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| medium | 441 | 30 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| medium | 441 | 40 | 8 | 8 | 0 | 0 | -inf (0) | 0.000596 | 0.0118 |
| deep | 441 | 5 | 8 | 8 | 3 | 172 | -7.57 | 0.006554 | 0.0268 |
| deep | 441 | 6 | 8 | 8 | 3 | 128 | -9.67 | 0.001518 | 0.0070 |
| deep | 441 | 7 | 8 | 8 | 3 | 84 | -14.81 | 0.001471 | 0.0067 |
| deep | 441 | 8 | 8 | 8 | 1 | 40 | -26.42 | 0.001471 | 0.0067 |
| deep | 441 | 9 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 10 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 15 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 20 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 25 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 30 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |
| deep | 441 | 40 | 8 | 8 | 0 | 0 | -inf (0) | 0.000000 | 0.0000 |

## Measured vs not run
Measured: everything above, synthetic mono 44.1 kHz, standalone stage with a reference differing from the processed input (a hit_detect before TR is not in this probe).
Not run: real recordings, other sample rates or channel counts, hit shapes other than the one synthetic, onset lag distribution on real material, hold_ms/rel_ms variation, blocks above 1024, hits placed to hit a specific history-shift boundary (positions vary with block phase but were not engineered), chain-level run through the C API (processing between input and TR cannot be injected via the public API), the optional block-441 side observation (not told what it is; the 441 cells equal 128 and 1024 in every metric). During calibration a spurious low-strength (4 to 6 dB) detection after the last hit showed up in some runs; not investigated. Nothing listened to.
