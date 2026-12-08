# 1ns-64 — why hit_detect misses ghost hit 6 (onset 441784) at 88200 Hz

Input: hushu-v8-bridge-rev7.tgz sha256 41362d4f21ee8607e4c7aa2fa36cf72d5a9d91f40d5b6e684cc4874881759f7a.
Diagnosis only, no src change. Linux g++ -std=c++17 -O2. EXECUTED unless labelled; Swift/macOS NOT_RUN.
Signal: the ghost class of the 1ns-58 matrix signal (generator `signal_58_sr.hpp`, same as 1ns-62):
quiet hiss x0.01 + prime hit + 8 test hits; ghost test hits carry only a 0.08x0.3 noise burst
(no 80 Hz thump, lo_s=0). Hit 6 = T[6] = 176640+52992*5+184 = 441784 at 88200.

## (a) Reproduction table (EXECUTED, API chain "hit_detect", rev7, ghost signal)

Per-cell detections of the 8 test hits, blocks 128/441/1024/8192 (identical at every block):

| rate | hit 6 | other misses |
|---|---|---|
| 44100 | detected (+311) | none (ndets 10: prime + 8 + 1 extra) |
| 48000 | detected (+13) | hit 1 missed at block 128 only |
| 82000 | detected (+24) | none |
| 84000 | detected (+101) | none |
| 88200 | **MISSED (all 4 blocks)** | none other (ndets 8: prime + 7) |
| 90000 | detected (+115) | none |
| 92000 | detected (+211) | hit 5 missed (all blocks) |
| 96000 | detected (+305) | none |

(offset = t_on - true onset in samples; full table `api_1ns64.csv`.)
So hit 6 is lost only at 88200; 92000 loses hit 5 instead; 48000/block-128 loses hit 1. Scattered
single-hit misses of threshold-edge ghost hits, not a systematic rate failure.

Unit-level replica of the process_block frame loop (verbatim copy + logging, `trace_1ns64.cpp`)
reproduces the API detections exactly at 88200/block 441 (t_on offsets +113/+587/+52/+476/+52,
miss at hit 6, +611/+23 — identical to the API row).

## (b) The rejecting gate (EXECUTED)

hit_detect.cpp:92: `fired = frame >= burn_in_ && zhi > z_thr_ && zlo > z_thump_min_ && frame - last_fire_ > min_gap_`
(z_thr_ 4.0, z_thump_min_ 1.0, hit_detect.hpp:51).

At 88200, in a 90-frame window around hit 6 (onset-50 ms .. onset+100 ms, block 441):
- burn-in: pass (hit at 5.01 s, burn_in_=344 hops = 0.5 s; trace column burn_ok=1 throughout).
- min-gap: pass (previous fire 409 hops earlier, min_gap_=17; min_gap_ok=1 throughout the window).
- TrailQ ready (n >> 20). Rate constants scale correctly in seconds (see gate table below).
- **The conjunction zhi > 4.0 && zlo > 1.0 never holds: 6 frames pass zhi, 17 pass zlo, 0 pass both.**
  The hi-band novelty (zhi) and the lo-band leakage novelty (zlo) peak on different frames:
  where zhi peaks (8.597) zlo is -0.008; where zlo peaks (2.724) zhi is -0.584; the best
  conjunction frame reaches only zhi=2.096 / zlo=0.643 (52% of the zhi threshold).

Statistic vs threshold, missed hit vs detected neighbour (block 441, from `trace_*_frames.csv`/`.log`):

| rate | hit | fired frame zhi | fired frame zlo | verdict |
|---|---|---|---|---|
| 88200 | hit 5 (detected) | 4.099 | 4.219 | fires, just above both thresholds |
| 88200 | hit 6 | max 8.597 / at zlo peak -0.584 | max 2.724 / at zhi peak -0.008 | **no frame with both** |
| 44100 | hit 6 (detected) | 4.099 | 2.726 | fires |
| 96000 | hit 6 (detected) | 5.126 | 2.483 | fires |

Gate constants per rate (from the trace logs): all ms-denominated constants scale correctly with sr
(burn_in 172/344/375 hops = 0.5 s; min_gap 8/17/18 hops = 25 ms; TrailQ window 689/1378/1500 hops = 2 s;
refine_back 1543/3087/3360 = 35 ms). What does NOT scale: the FFT frame Nf=2048 (46.4 ms at 44.1k,
23.2 ms at 88.2k), the bin grid (lo band 40-250 Hz: 10 bins at 44.1k, 5 at 88.2k; hi band 279 vs 139
bins), and the per-hit noise content (below).

## (c) Verdict: signal artifact, not a detector constant (EXECUTED evidence)

1. The ghost test hits are marginal BY CONSTRUCTION: no thump (lo_s=0), 0.3x noise burst. Fired ghost
   hits sit right at the thresholds (zhi 4.1-11.9 across rates; hit 5 at 88200 fires at zhi 4.099).
2. Each rate draws a DIFFERENT noise realization for a given hit: the burst comes from one shared LCG
   stream (hr{99}) consumed in HITLEN=0.05*sr chunks, so hit 6's burst is hr[11025,13230) at 44100 but
   hr[22050,26460) at 88200. Hit-to-hit and rate-to-rate outcomes wobble randomly at the edge — exactly
   the observed scatter (88200 loses hit 6, 92000 loses hit 5, 48000/128 loses hit 1).
3. The 88200-specific mechanism: with a 23.2 ms analysis frame against the 20 ms burst decay
   (exp(-t/0.02)), the burst's lo-band leakage peak and hi-band novelty peak land on different hops,
   and the AND at hit_detect.cpp:92 never closes for this realization.

Smallest fix (text only, no src changed): none indicated detector-side — the gate works as tuned and
the same signal fires at 6 of 7 other rates; this is the synthetic ghost class sitting on the
threshold. If the lab wants the matrix itself stable across rates, fix the SIGNAL: draw each hit's
noise from a per-hit seed (e.g. hr re-seeded per hit) so realizations stop shifting with sr, and/or
give ghost hits a small thump (lo_s > 0) so the zlo gate measures hit content instead of leakage.
If instead the detector should catch thump-less edge hits at high rate, the only levers are the :92
conjunction or z_thump_min_ (hit_detect.hpp:51) — that is a retune with a false-fire budget on loud
flat hiss ("measured false-fire-free" property), not a small fix, and it is out of scope here.

## Files

- `api_1ns64.csv` — rate x block x hit detection table (a).
- `trace_1ns64.cpp` — unit-level logging replica (validated against the API row); `diag_1ns64.cpp` — API driver.
- `trace_{44,88,96}_blk441_frames.csv` — per-frame zhi/zlo/TrailQ stats/gates around hits 5-7;
  `trace_{44,88,96}_blk441.log` — fire list + gate constants.
- Build/run: g++ -std=c++17 -O2, dsp fft/filters/stft/spectral .cpps linked; executed on this Linux box.
- No audio files, no held files, no credentials. Secret scan: clean. Swift/macOS NOT_RUN.
