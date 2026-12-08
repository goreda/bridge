# 1ns-71 — rev10: hit_detect onset refine independent of the block schedule

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS NOT_RUN.
Base: published rev9 (package sha256 5d5908b2...), the reset tree of 1ns-73.
Package: hushu-v8-bridge-rev10.tgz, 110340 B, sha256 c32bdb7d39153d68f9ed8fbe51ea9b17b9e6fbda88b919a83e0aa098c1b61691.

(a) Change (diff rev9-to-rev10.diff, 168 lines, 5 files): hit_detect.hpp gains
env_keep_ (2048 + refine_back, set in init); hit_detect.cpp sizes envh_ by
env_keep_ + old size + 2048 and shifts history by clock_ - env_keep_ - t0_,
so the refine window [t_frame_end - refine_back, t_frame_end) never clamps at
t0_. Plus tests/cpp/test_schedule_invariance.cpp (new) and its CMakeLists.txt
registration, plus the README changelog sentence. Nothing else: no allocation
rule, guard, wrapper or delay change.

(b) Required results:
(1) Schedule invariance: the 1ns-69 harness on the same 2000 (signal seed
    1000, schedule seeds 1..1000 per rate) at 44100 and 48000: 0/1000 differ
    at 44100, 0/1000 at 48000; detection lists bit-equal to uniform 8192
    (rev9: 1723/2000 differed). CSVs r10sum_*.csv; detail CSVs carry headers
    only (no differing detection). EXECUTED.
(2) Audio bit-identity on the 1ns-60 grid (20 seeds x 3 chains x 2 sr x 2 ch
    x 7 blocks = 1680 cells, harness_1ns71.cpp, rev9 lib built from the
    verified package extract): 1680/1680 cells bit-identical. EXECUTED.
(3) Strength and class: equal to rev9 in every cell (0 strength diffs,
    0 klass diffs, 0 count mismatches over all cells and stages). EXECUTED.
(4) test_noalloc passes (env_keep_/envh_ sizing happens in init, i.e. at
    create): ctest 13/13 on the rev10 tree and on a fresh extract of the
    package. EXECUTED.
(5) Delay unchanged: hushu_chain_delay_frames probed on both libs for
    hit_detect / transient_restore_hd / hit_detect;transient_restore_hd at
    44100/48000/96000: identical (2048/2048/4096 at all rates). EXECUTED.
(6) Memory per instance (envh_ floats x 4 B, sizing formula in init; other
    members unchanged; matches the 1ns-69 shadow measurements):
    44100: 64.8 kB (rev9 42.2), 48000: 66.9 kB (rev9 43.8),
    96000: 92.8 kB (rev9 63.0). EXECUTED (source-derived, same method as 1ns-69).

(c) Onsets that change against rev9: on the 1680-cell grid, 206 detections,
onset-time only, max |dt| 10.60 ms (grid audio 3 s per cell). On the 1ns-69
multiples-of-128 surface (246 cells, incl. 8 s ghost) the same change moved
223 onsets, max 22.96 ms. README changelog sentence added:
"rev10 (1ns-71): hit_detect onsets are now schedule-invariant; onsets
reported within 35 ms after a history shift were up to about 23 ms late in
rev6 to rev9."

Stop rule not triggered: (1) and (2) hold together.
secret scan: clean
