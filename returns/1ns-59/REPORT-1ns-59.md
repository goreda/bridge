# REPORT-1ns-59: reconcile the two pre_ms findings (1ns-55 d1 vs 1ns-58)

Measurement only. No src/ change, no fix, synthetic signal, nothing listened to, no audio files.
Base package: hushu-v8-bridge-rev5.tgz, sha256 cc10480a30b278cd18a3ac059fbdb1cf9ae854c5ae098f9bd0f19e5d777f9c93 (verified; the tree was only read and linked against - sha256sum -c after the runs: 0 failures). Inputs: the 1ns-58 return (matrix probe, sha256 27952ce69fd721b70f18bdd748f56aee59797527ceccc6474baf079c6c51854b) and the 1ns-55 return (its probe, sha256 47a767f2ee7656bc1bfca0ef71d58a95807c48c0744689e0963b0d888d8de21e).
Built on Linux, g++ 11.4.0 -O2 -std=c++17, 44.1 kHz mono, stage driven directly as in both prior probes.

## The reconciliation (one paragraph)

The two findings do not disagree; they count different losses on different corrections. When a detection fires inside the block starting at clock_, the stage writes the bump into its weight history at [t_on - pre, ...). Samples earlier than that block's emission horizon (clock_ - 2048) were already emitted: writes there are dead and that part of the correction is lost. Because the horizon always stays at least 632 samples before the refined onset (2048 lookahead - 1544 refine_back + 128 hop), this clip can only eat PRE-ROLL, never the head at/after the onset. 1ns-55 d1 ran a broadband correction (processed = 0.5*reference, so d is nonzero everywhere) and counted the clip: it loses real pre-roll energy, first at 25..30 ms. 1ns-58 ran d = bandpass(hit), which is causal and therefore exactly zero before the onset, and counted only post-onset samples: the same clips happen on its signal (margins go negative at 40 ms, this run) but cost exactly 0 energy and 0 post-onset samples, so it reported no loss at 40. The post-onset head loss 1ns-58 did find (pre_ms <= 9) is the opposite regime: pre shorter than detection lag plus the 88-sample ramp, which the 1ns-55 margin metric cannot see because its expectation is built from the detections themselves. Both findings are correct; they are two disjoint mechanisms in two disjoint pre_ms ranges.

## (a) Matrix rerun with pre-roll/head split + (b) 1ns-55 probe on the same signal

Probes: probe_pre_ms_split.cpp ((a): the 1ns-58 matrix, loss split into pre-roll vs head, plus the 1ns-55 margin per detection) and probe_pre_ms55_on_58.cpp ((b): the 1ns-55 method verbatim - processed = 0.5*ref, margin, output-vs-expectation - on the 1ns-58 signal). Signal: signal_1ns58.hpp rebuilds the 1ns-58 signal exactly (same LCGs, recipe, calibrated class amplitudes from its calibration notes). Grid: 3 classes x blocks 128/441/1024 x pre_ms 5,10,12,15,20,25,30,40,50 (the requested 12..50, plus 5 and 10 to answer (c)). 81 cells, 8 hits each.

Verification (logs/verification.log): probe (a) at the overlapping cells reproduces the published 1ns-58 matrix_cells.csv exactly (all 21 block-441 rows: detections, lost-head counts, worst samples, dB). Probe (b) in SIGNAL55 mode (the original 1ns-55 fixture) reproduces the published 1ns-55 d1_pre_ms.log exactly on every common row (margins, max abs, sample counts; first clip on that fixture is at 25 ms, between its 20 and 30 grid points).

Definitions: pre-roll lost samples = samples in [t_on - pre, true onset) where the expected bump weight (detections + the stage's own bump shape) exceeds the emitted weight by > 1e-3; head lost samples = the 1ns-58 definition (from true onset until emitted w >= 0.999). Energies in dB of the fixed 18 ms bump window. Margin = (t_on - pre) - (block_start - 2048), negative = bump head landed in emitted samples (1ns-55 definition, counted over all non-prime detections as in 1ns-55). 0 energy shown as 0 below (all cells are -inf; see CSVs).

| class | pre_ms | pre-roll lost samples (worst) | pre-roll dB | head lost samples (worst) | head dB | 1ns-55-method: bumps clipped / worst margin | out-vs-expected max abs |
|---|---|---|---|---|---|---|---|
| ghost | 5 | 0 | 0 | 178 | -5.4 | 0 / 1231 | 3.734e-09 |
| ghost | 10 | 0 | 0 | 0 | 0 | 0 / 1010 | 3.734e-09 |
| ghost | 12 | 0 | 0 | 0 | 0 | 0 / 922 | 3.734e-09 |
| ghost | 15 | 0 | 0 | 0 | 0 | 0 / 790 | 3.734e-09 |
| ghost | 20 | 0 | 0 | 0 | 0 | 0 / 569 | 3.734e-09 |
| ghost | 25 | 0 | 0 | 0 | 0 | 0 / 349 | 3.734e-09 |
| ghost | 30 | 0 | 0 | 0 | 0 | 0 / 128 | 3.734e-09 |
| ghost | 40 | 312 | 0 | 0 | 0 | 6 / -313 | 0.004431 |
| ghost | 50 | 753 | 0 | 0 | 0 | 9 / -754 | 0.03478 |
| medium | 5 | 0 | 0 | 178 | -5.4 | 0 / 1253 | 3.734e-09 |
| medium | 10 | 0 | 0 | 0 | 0 | 0 / 1032 | 3.734e-09 |
| medium | 12 | 0 | 0 | 0 | 0 | 0 / 944 | 3.734e-09 |
| medium | 15 | 0 | 0 | 0 | 0 | 0 / 812 | 3.734e-09 |
| medium | 20 | 0 | 0 | 0 | 0 | 0 / 591 | 3.734e-09 |
| medium | 25 | 0 | 0 | 0 | 0 | 0 / 371 | 3.734e-09 |
| medium | 30 | 0 | 0 | 0 | 0 | 0 / 150 | 3.734e-09 |
| medium | 40 | 290 | 0 | 0 | 0 | 3 / -291 | 0.004183 |
| medium | 50 | 731 | 0 | 0 | 0 | 9 / -732 | 0.03478 |
| deep | 5 | 0 | 0 | 172 | -7.6 | 0 / 1464 | 7.451e-09 |
| deep | 10 | 0 | 0 | 0 | 0 | 0 / 1243 | 7.451e-09 |
| deep | 12 | 0 | 0 | 0 | 0 | 0 / 1155 | 7.451e-09 |
| deep | 15 | 0 | 0 | 0 | 0 | 0 / 1023 | 7.451e-09 |
| deep | 20 | 0 | 0 | 0 | 0 | 0 / 802 | 7.451e-09 |
| deep | 25 | 0 | 0 | 0 | 0 | 0 / 582 | 7.451e-09 |
| deep | 30 | 0 | 0 | 0 | 0 | 0 / 361 | 7.451e-09 |
| deep | 40 | 0 | 0 | 0 | 0 | 1 / -80 | 0.00212 |
| deep | 50 | 312 | 0 | 0 | 0 | 8 / -521 | 0.03478 |

### Cells where the block size changes the result (worst lost samples, pre-roll/head; all other cells block-identical)

| class | pre_ms | block 128 | block 441 | block 1024 |
|---|---|---|---|---|
| ghost | 40 | 257/0 | 312/0 | 1/0 |
| ghost | 50 | 698/0 | 753/0 | 2180/2205 |
| medium | 40 | 148/0 | 290/0 | 1/0 |
| medium | 50 | 589/0 | 731/0 | 2180/2205 |
| deep | 40 | 10/0 | 0/0 | 0/0 |
| deep | 50 | 451/0 | 312/0 | 2190/2205 |

Per-cell data with verdict codes (N no-loss, H head-only, P pre-roll clip, D whole-drop) is in recon.csv; per-hit data in split_hits.csv and b55_hits.csv.

## What the cells say, and why they differ

- pre 5..20 ms (all 45 cells): no pre-roll clip anywhere (every margin positive, worst +349 samples at 25 ms). The only loss is head loss at 5 ms (178/172 samples worst, -5.4/-7.6 dB), and it is invisible to the 1ns-55 method (out-vs-expected ~4e-9) because that expectation is detection-anchored: it verifies the bump is applied as scheduled, not that the schedule covers the true onset. Cells marked a-only/H in recon.csv.
- pre 25..30: still clean on the 58 signal (worst margin +128 at 30 ms). On the 55 fixture the first clip appears at 25 ms. The threshold is hit-phase and detection-lag dependent (clip iff pre > 2048 + (t_on - clock_)), so the exact first-clip point is a property of the signal, not a constant.
- pre 40: clips on the 58 signal too (1 to 7 bumps per cell, worst margin -313). probe (a) counts up to 312 lost pre-roll samples with exactly 0 energy (causal d), so the 1ns-58 head metric stays clean: this is exactly why 1ns-58 reported no loss at 40 while 1ns-55-style accounting flags it. With broadband correction ((b), out-vs-expected) the same clips cost up to 0.0044 abs.
- pre 50: clips universal at blocks 128/441 (worst margin -754, up to 753 lost pre-roll samples; (b) out-diff up to 0.035). New at block 1024: for some hit phases the detection block coincides with a history-shift block, so t0_ == the emission horizon and a negative margin means the k0<0 guard drops the WHOLE bump: 1 to 2 hits per cell lose their entire restoration (head 2205 samples = the whole hit, 0.00 dB of bump energy). At pre <= 40 the guard never triggers, confirming 1ns-58's note, but its "no whole-bump drop" does not extend to 50 ms / block 1024.
- The 1 extra non-prime detection per run (10 total: prime + 8 test + 1 spurious after the last hit, the one 1ns-58 noted) is clipped too at 40/50 ms and explains the cells where only the 1ns-55-method column flags loss (e.g. deep/441/40): its bump sits outside every test hit's window, so the per-hit metrics do not count it.

## (c) Plain statement for default pre_ms 10 and the range 5..20 ms

In 5..20 ms the head loss is the larger loss - it is the only one that occurs. The pre-roll clip does not occur in this range at all (smallest margin +349 samples, about 8 ms, at 20 ms). Head loss at 5 ms is up to -5.4 dB of bump energy (29 percent); at 6..9 ms it falls off (-7.7, -12.7, -23.4, and 2 samples at -80.9, from the 1ns-58 supplementary grid, reproduced here); at 10 ms and above it is exactly 0. The total loss is smallest - zero, in every class and block - for every pre_ms from 10 to 20 ms. The default 10 ms is the first point of that zero plateau and the safest end of it: it has the largest distance to the clip regime (margin >= 1010 samples, about 23 ms) while losing nothing. Raising pre_ms inside 10..20 buys nothing on this signal and only spends clip margin (at 20 ms the margin is down to about 13 ms). Keep 10.

## Measured vs not run

Measured (EXECUTED, synthetic, Linux): everything above; both probes and both verification runs; the exact reproduction of the 1ns-58 cells and the 1ns-55 d1 log.
NOT_RUN: real recordings, other sample rates or channel counts, hold_ms/rel_ms variation, blocks above 1024, a hit_detect stage in the path (processing between input and TR cannot be injected via the public API; both probes drive the stage directly), onset lag distribution on real material, macOS/Accelerate, M1 numbers, any listening. The 441 side observation from 1ns-55 still not investigated (not in this packet).

Files: REPORT-1ns-59.md, probes/ (probe_pre_ms_split.cpp, probe_pre_ms55_on_58.cpp, signal_1ns58.hpp, probe_common.hpp), csv/ (split_cells, split_hits, b55_cells, b55_hits, recon), logs/ (build + run + verification). No audio, no held files, no src/ changes.
secret scan: clean
