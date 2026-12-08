# 1ns-63 — offline path: differential and edge review

Base: hushu-v8-bridge-rev6.tgz (e5e8acb4…) and rev2 (56644a3a…). Read-heavy pass: no src/ change in either rev.
Linux g++ -std=c++17 -O2. Every claim EXECUTED unless labelled NOT_RUN. Swift/macOS NOT_RUN.
Harness: `harness_1ns63.cpp` (dlopen both libhushu.so, RTLD_LOCAL), spot checks `shiftcheck.cpp` / `shiftloc.cpp`.
Data: `grid_1ns63.csv` (240 cells x 3 pairs), `naninf_1ns63.csv` (32 runs), `cap4096.log`.

## (a) Offline path vs live (EXECUTED)

Grid: the 1ns-60 grid — chains hit_detect / transient_restore_hd / hit_detect;transient_restore_hd,
sr 44100+48000, channels 1+2, seeds 1000-1019, 3.0 s hiss+hits (nhits 5-9 by seed, 1ns-60 generator).

**rev6 offline vs rev6 live (blocks 441 and 8192): 0/240 cells bit-identical; first differing sample is 0
in every cell; max abs diff up to 1.386 (full-scale misalignment).** This is the documented delay
compensation, not a defect: every lookahead stage declares 2048 frames (hit_detect.hpp:68,
transient_restore_hd.cpp:25), live output carries the summed delay, offline trims it
(chain.cpp:108 `out = cur[i + delay_]`). Re-aligned by the delay (spot check, EXECUTED):
- hit_detect-only: shifted(2048) live == offline bit-identical over all 130252 compared samples.
- hit_detect;transient_restore_hd: shifted(4096) bit-identical except the first 4357 live samples
  (225 samples, max diff 0.017): the live reference delay line starts zero-padded
  (chain.cpp:17,40-44) while the offline reference is the true input from sample 0; pure burn-in,
  both paths agree afterwards.

**rev2 offline vs rev6 offline: 160/240 bit-identical.** hit_detect (80/80) and
transient_restore_hd-only (80/80) identical. The 80 hit_detect;transient_restore_hd cells all differ,
first diff at the first TR fire (28129-31750 @44.1k ≈ 0.64-0.72 s; 29997-63492 @48k), max abs
0.59-0.86. This mirrors the known live rev2↔rev5+ divergence at the first TR fire (1ns-60: stage-1
detection differences, first differing sample ~0.68 s) — the offline path adds no new rev2/rev6 delta.

## (b) NaN / Inf input (EXECUTED)

One NaN (resp. one Inf) sample at index 100000 of a 3 s mono 44.1k hiss+hits signal (seed 1000, 7 hits).
Live @441 and offline, rev2 and rev6, chains hit_detect and hit_detect;transient_restore_hd (32 runs).
`hushu_chain_process*` returns 0 in all runs — non-finite input propagates silently, no error.

- **hit_detect only, rev2 == rev6 (identical behaviour):** exactly 1 non-finite output sample —
  at 102048 live (poison + 2048 delay), at 100000 offline (delay-compensated). The audio path recovers
  immediately and later blocks stay finite. The detection store keeps 1 (NaN) / 2 (Inf) non-finite
  entries (non-finite time_s/strength_db); later detections are finite (6-7 dets total on the 7-hit signal).
- **hit_detect;transient_restore_hd, both revs:** the output never recovers — non-finite from the first
  affected sample to the end of the 3 s signal (~28k-34k samples, last sample non-finite).
  First affected sample: live 102048 (rev2) / 104096 (rev6) = poison + chain delay (2048 / 4096);
  offline 97952 (rev2) / 100000 (rev6). The TR stage's histories and filter state carry the poison
  forward indefinitely. Detections as in hit_detect-only (1-2 non-finite entries, store keeps accepting).

## (c) >4096 live detections at the API level (EXECUTED)

Reached. Chain hit_detect, 44100 Hz mono, block 441, rev2 and rev6 in parallel over the same streamed
signal: 0.05 RMS hiss + hits every 150 ms (amp 0.8, 1ns-60 snap+thump shape), generated per block.
Note: 1ns-60's 40 ms spacing stopped firing after 8 (adaptive TrailQ statistics); at 150 ms every hit
fires — 4630 hits fed over 695 s of audio, 4630 detections on both revs (rev2's store is unbounded and
serves as ground truth).

- rev6 `hushu_chain_detections` returned exactly **4096**, element-for-element equal (time_s,
  strength_db, klass, bit-compared) to the **newest 4096** of rev2's 4630: oldest 534 dropped, order
  preserved (rev6[0].time = rev2[#534].time = 80.650884 s; rev6[last] = rev2[#4629] = 694.904399 s).
- Mid-stream snapshot at 4197 total fires: rev6 already returned 4096 with first = fire #102 — the
  window slides continuously (drop-oldest on every new fire past 4096, stage.hpp:34 push_detection).
- So the cap changes only WHICH detections are returned: the newest 4096, complete and in order;
  nothing about the audio path or detection timing.

## Packaging / labels

- All of the above EXECUTED on Linux g++ -std=c++17 -O2 against the verified rev2 and rev6 builds.
- Swift/macOS NOT_RUN (no Mac in this lab).
- No src/ change in either rev. No audio files, no held files, no credentials. Secret scan: clean.
