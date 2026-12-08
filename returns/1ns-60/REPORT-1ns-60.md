# REPORT 1ns-60 — second-reader differential test, hushu v8 rev2 vs rev5 (rev3 allocation-free rewrite)

Date: 2026-12-08. Tester: second reader (bridge desk). Machine: Linux x86-64, gcc 11.4.0, cmake 3.22.1,
both cores built `Release -O3`, portable FFT backend, `libhushu.so` (SHARED). Synthetic inputs only.
Nothing was listened to. No src/ files were modified; both packages were used byte-as-shipped.

## Inputs (hashes verified)

- rev2 `hushu-v8-bridge-rev2-12d9acd1.tgz` sha256 `56644a3a248be3a5cd05f7ea1fef108c409147ce00680a6b217e661cf68dd6ad` — MATCH
- rev5 `hushu-v8-bridge-rev5-cfbebe31.tgz` sha256 `cc10480a30b278cd18a3ac059fbdb1cf9ae854c5ae098f9bd0f19e5d777f9c93` — MATCH

Scope note: only the rev2 and rev5 packages were supplied (no rev3/rev4 packages). The four files the
packet names (`hit_detect.cpp/.hpp`, `stage.hpp`, `fft.cpp`) carry only the allocation-free rewrite, so the
rev2->rev5 diff of those files is reported as the rev3 diff. Differences in `chain.cpp`, `api.cpp`,
`hushu.h`, `transient_restore_hd.cpp`, `wrappers/gorav` belong to rev4 (TR reference alignment) and rev5
(API hardening, tests) and are listed separately at the end.

## (a) Diff table — the four files, rev2 -> rev3(=rev5 for these files)

| # | Topic | rev2 (file:line) | rev5 (file:line) | Behavioural difference? |
|---|-------|------------------|-------------------|--------------------------|
| 1 | TrailQ equal-value ordering | `src/stages/hit_detect.cpp:12-24` — `std::multiset` + `buf_.find(q_.front())` erases an unspecified equal element | `src/stages/hit_detect.cpp:11-26` — sorted `std::vector`, `lower_bound` erases the first equal element (`:15`, insert `:21`) | **None on outputs.** Equal doubles are indistinguishable in a sorted sequence; median/IQR are pure index selections (`n/2`, `0.75n`, `0.25n`) in both. Measured: 20,000 duplicate-heavy random pushes, med/IQR bit-identical every step (`test_trailq.cpp`, `trailq_trace.txt`; rev2 trace identical by `cmp`). Untested edge: NaN inputs — `multiset::find(NaN)` fails to erase (slow leak), `lower_bound` inserts NaN at begin; neither is exercised by float audio and neither path existed before/after in a comparable way. |
| 2 | Window edge (frames per block) | `hit_detect.cpp:159` `steps = (x.size() - Nf) / hp` with `x.size() = Nf + n` | `hit_detect.cpp:176` `steps = n / hp` | **None.** Algebraically identical for every n. Same for the frame-buffer tail copy `:186` (`x.data() + (x.size()-Nf)`) vs `x + n`. |
| 3 | Window size at non-44.1 kHz | ctor/init sr-derived constants (`q_lo_`/`q_hi_` win `max(8, 2*sr/hp)`, `refine_back = 0.035*sr`, `envh_` size `Nf + 0.1*sr + 4096`) | identical formulas, unchanged | **None on outputs.** New in rev3: `maxBlockFrames(sr) = 2048 + 0.1*sr + 4096` (`hit_detect.hpp:70`) — a *create-time* block acceptance limit that scales with sr (10554 @ 44.1k, 10944 @ 48k), enforced in `hushu_chain_create` (rev5 `api.cpp`). rev2 had no limit; a block above `envh_` capacity walked out of bounds (UB). |
| 4 | Detections ring-full | `hit_detect.cpp:183` `dets_.push_back(...)` — unbounded | `hit_detect.cpp:201` `push_detection(...)`; `src/core/stage.hpp:34-38` — cap `kMaxDetections = 4096`, when full the OLDEST is dropped | **Yes, by design, above 4096 detections per stage.** rev2 returns all detections; rev5 returns the newest 4096, in order. Measured at unit level (`test_pushdet.cpp`): 5000 pushes -> size 4096, first = element 904, last = 4999, order errors 0. API-level >4096-fire run: NOT RUN (see below). |
| 5 | First-block | `hit_detect.cpp:51` `floor_.assign(P, P+nb)` on first frame (also sizes the vector) | `hit_detect.cpp:48-49` `floor_`/`refv_` pre-sized in `init()`; `:52` `std::copy` fills on first frame | **None.** Same values; only allocation timing moved. `HitDetectStage::init` (`:117-129`) adds `dets_.reserve(4096)`; chain ctor/finalize preallocate planes and call `prepare(block)` (`chain.cpp`). |
| 6 | Block-size-change | `process_block` allocated every scratch buffer per call; any n <= chain block | `hit_detect.cpp:131-141` `prepare()` sizes all scratch; `:145` re-prepares only if n exceeds the prepared size (standalone misuse path; the chain enforces `frames <= block_`) | **None on outputs.** Measured: variable-schedule cells (create block 8192, blocks cycling 32/100/128/441/1000/4096/8192) — see (b). |
| 7 | Per-block / per-hop scratch | rev2: fresh `det_sig/bp/env/x/fr/spec/P/merged/ref` every block/frame (`hit_detect.cpp:56`, `:159-171` region) | rev5: preallocated members (`hit_detect.hpp:54`, `:84-86`; `hit_detect.cpp:145-213` write through `.data()` pointers) | **None on outputs.** Same arithmetic in the same order. |
| 8 | FFT work buffers | `src/dsp/fft.cpp:70` per-call `tmp` vector copy; `:97`,`:108` per-call `full` vector | `src/dsp/fft.cpp:48-49` `tmp_`/`full_` preallocated in ctor; `:72-73` `memcpy` into `tmp_`; `:99-100`, `:109-110` reuse `full_` | **None.** `memcpy` and copy-construction move identical values; butterfly order unchanged. Confirmed bit-identical by every cell below. |
| 9 | Stage interface | `src/core/stage.hpp` — no cap, no prepare, no block limit | `stage.hpp:34-38` `kMaxDetections`/`push_detection`; `:51` `prepare()`; `:56` `maxBlockFrames()` | API surface for rows 3/4/6. `Detection`, `BlockContext`, `process_block` signatures unchanged. |

## (b) Differential run — live float output, rev2 vs rev5

Method: one harness (`diff_harness.cpp`) dlopens both `libhushu.so` (RTLD_LOCAL) and feeds bit-identical
interleaved float input to both. Signals: synthetic tape hiss (Gaussian, RMS ~ -26 dBFS) plus 5-9
tonbak-like hits (broadband snap + 90-210 Hz thump, 90 ms decay), 3.0 s per cell, 20 seeds
(1000-1019). Specials: silence, full-scale square (+-0.999, 100-sample half-period), DC +0.5.
Grids: chains {`hit_detect`, `transient_restore_hd`, `hit_detect;transient_restore_hd`} x sr {44100, 48000}
x channels {1, 2} x block {32, 100, 128, 441, 1000, 4096, 8192}; plus 48 variable-schedule cells
(create block 8192, block size cycling through all seven sizes mid-stream). Total measured cells: **1980**
(1680 hiss+hits grid, 252 specials, 48 variable-schedule). Full data: `diff_1ns60.csv`, `diff_1ns60.log`.

**Results**

| Chain | Cells | Bit-identical float out | Detections identical |
|-------|-------|------------------------|----------------------|
| hit_detect | 660 | 660 / 660 | 660 / 660 |
| transient_restore_hd | 660 | 660 / 660 | 660 / 660 (store empty or equal) |
| hit_detect;transient_restore_hd | 660 | 420 differ / 240 identical | stage 0 (hit_detect) identical in ALL 660; stage 1 (TR) differs exactly in the 420 |

The 240 identical combined-chain cells: all block-32 and block-100 hiss cells (block < hop 128 -> TR's
frame loop runs `steps = n/hp = 0` frames, no detection ever fires, output is the pure 2048-sample delay in
both revs), and all silence/DC and most square cells (nothing fires).

## (c) Non-bit-identical cells and detection differences

Every non-bit-identical cell (420) is the `hit_detect;transient_restore_hd` chain, and every one is the
**rev4 reference-alignment change, not the rev3 rewrite**:

- rev2 `chain.cpp` handed EVERY live stage the current undelayed input as `ctx.reference`.
  rev5 `chain.cpp` hands each live stage the chain input delayed by the summed lookahead of the live
  stages before it (`ref_hist_` delay line; `preceding`), so TR's reference now matches the
  2048-sample-delayed signal it actually processes. TR therefore fires and places its restoration bumps on
  the aligned reference — the intended rev4 fix. Expected by the packet ("will differ by design after rev4").
- In all 420: stage-0 `hit_detect` detections are bit-identical (count equal, dt = 0, ds = 0). The
  differing detections are stage 1 (TR) only.
- first differing sample: at the first TR fire, earliest 29958 (~0.68 s @44.1k — TR's 0.5 s burn-in pushes
  its first fire past the first hit), latest 225352 (variable schedule @48k). max |diff| 0.567-1.139,
  i.e. full-transient-scale differences where a bump is/isn't applied — consistent with an alignment fix,
  not with numerical noise.
- 4 square-wave special cells (block 1000) differ through the same mechanism: square edges fire TR on that
  block schedule.
- No create failures in either rev across the whole grid (all blocks <= 8192).

## API/ABI edge behaviour (measured, `test_api_edge.cpp`)

- create with block 16384 (above both stage limits): rev2 **creates** (then an oversize live block would
  exceed `envh_` capacity — UB); rev5 returns **NULL**.
- process 256 frames on a block-128 chain: rev2's `Chain::process` **throws std::runtime_error across the
  C boundary** (measured: a C++ exception propagates out of `hushu_chain_process`; through a Swift/C caller
  that is a crash). rev5 returns **-1 and leaves the block byte-untouched** (measured).

## Measured vs not run

Measured: everything above — 1980 live cells, TrailQ equivalence (20k pushes, duplicate-heavy),
push_detection ring semantics (5000 pushes), API edge cases, both builds.

NOT RUN:
1. **API-level >4096-fire (detections-ring-full) scenario.** Attempted with 4600 dense synthetic hits at
   40 ms spacing (`ring_1ns60.csv`): the adaptive statistics (2 s TrailQ window + 25 ms min-gap) stop the
   detector after 8 fires — dense hits ARE the signal then, so >4096 live detections could not be induced
   with synthetic hits in the time budget. Ring semantics are instead verified directly on
   `push_detection` (cap 4096, drop-oldest, order preserved) and the rev2 side is plain unbounded
   `push_back` in source. The >4096 API-level case remains open for the integrator's real material.
2. **Offline path** (`hushu_chain_process_offline`): out of packet scope (live float output was asked);
   note rev5 also delays the offline reference by `preceding` with zero-padding — worth its own pass.
3. **NaN/Inf inputs** (theoretical TrailQ ordering divergence, see row 1 note).
4. **macOS / Accelerate backend** — portable FFT only here, per package docs.
5. **v7_stage and pre-pass stages** — unchanged between revs, not exercised.

## Plain reading

The rev3 allocation-free rewrite is behaviour-preserving everywhere I could measure: 1320/1320
single-stage cells and 240/240 no-fire combined cells bit-identical, hit_detect detections bit-identical in
all 1980 cells, TrailQ bit-identical under duplicate stress, FFT unchanged in value. The only output
differences anywhere are exactly the intended rev4 reference alignment on the two-stage chain, plus the
documented 4096-detection cap. The rev5 API hardening (NULL on oversize create, -1 + untouched block on
oversize process, no exception across the C boundary) is real and measured — it fixes a genuine crash/UB
path in rev2. Nothing in the rewrite itself changes a sample.

## Package contents

`REPORT-1ns-60.md`, `diff_harness.cpp`, `test_trailq.cpp`, `test_pushdet.cpp`, `test_api_edge.cpp`,
`diff_1ns60.csv` (1980 cells), `diff_1ns60.log` (per-cell per-stage detection detail + ring attempt log),
`ring_1ns60.csv`, `trailq_trace.txt` (rev5; rev2 trace byte-identical, verified by cmp), `SHA256SUMS`.
No audio files, no credentials.
