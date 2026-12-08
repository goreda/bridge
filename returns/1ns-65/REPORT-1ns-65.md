# 1ns-65 — Non-finite input guard for hushu_chain_process

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS: NOT_RUN. Input: rev7 (sha256 41362d4f21ee8607e4c7aa2fa36cf72d5a9d91f40d5b6e684cc4874881759f7a). Output: rev8.

## (a) Where non-finite poison is stored, and which state never flushes

A NaN or Inf sample entering `hushu_chain_process` propagates into stage state. Per stage:

- **transient_restore_hd** keeps five pieces of state:
  - `SosFilter::w_` DF2T section memories (`include/hushu/core/filters.hpp:26`; feedback recurrence at `src/core/filters.cpp:77-79`), instanced as `ref_filt_` / `out_filt_` and run at `src/core/transient_restore_hd.cpp:120-121`. A non-finite sample enters the recurrence `w0 = x - a1*w1 - a2*w2` and every later output stays non-finite. **Never flushes** — the feedback loop has no path that removes a non-finite `w_`.
  - `env_state_` scalar envelope IIR (`src/core/transient_restore_hd.cpp:134-136`): `env = a*env + (1-a)*x`. Same structure, same result: once non-finite, `a*env` is non-finite forever. **Never flushes.**
  - `xh_ / dh_ / wh_ / envh_` history buffers flush by shifting (`src/core/transient_restore_hd.cpp:139-151`), so a poisoned sample leaves after the history length.
- **hit_detect**:
  - `floor_` (noise-floor estimator): a NaN input is sticky in the estimator, but the floor is consumed through `max(median, floor_)`, so a NaN floor is masked downstream. Degraded, not poisoning.
  - `TrailQ::sorted_`: a stale non-finite value can remain in the sorted container (it is never erased by value comparison), biasing later quantile reads.

Net: the never-flushing poison lives in the IIR feedback states — `SosFilter::w_` (filters.cpp:77-79, driven from transient_restore_hd.cpp:120-121) and `env_state_` (transient_restore_hd.cpp:134-136). Once any non-finite sample passes through transient_restore_hd, all later blocks are corrupted regardless of how clean the new input is.

## (b) The two candidate guards, cost, and recommendation

- **Option 1 (shipped, rev8): reject at the chain entry.** `hushu_chain_process` and `hushu_chain_process_offline` scan the `frames*channels` input for `!std::isfinite` before any stage runs and return new code **-3**. The block is untouched, nothing is stored, all state stays clean. Covers every stage's state, not just transient_restore_hd. Implemented in `src/core/api.cpp`; `-3` documented for both calls in `include/hushu/hushu.h`.
- **Option 2 (measured, not shipped): zero non-finite samples inside transient_restore_hd only.** Built and benchmarked for cost comparison only. Rejected: it silently modifies the audio (violates the no-silent-clamp house rule), it leaves hit_detect's `floor_`/`TrailQ` exposed to the same poison, and it fixes one stage while the bug class is chain-wide.

Bit-identity (clean-signal): rev7 vs rev8 byte-compared over the full 1ns-60 grid — 3 chains × 2 rates (44100/48000) × mono/stereo × 7 block sizes × 20 seeds = **1680 cells, 1680/1680 bit-identical** (grid_*.csv).

Cost (ns/block; chain hit_detect;transient_restore_hd, 44100 Hz mono, Linux g++ -O2; 3000/3000/400 iters at 128/441/8192):

| block | rev7 | opt1 entry reject | delta | opt2 TR zeroing | delta |
|---|---|---|---|---|---|
| 128 | 241,992 | 244,049 | +0.85% | 243,144 | +0.48% |
| 441 | 730,980 | 741,366 | +1.42% | 729,508 | -0.20% |
| 8192 | 15,364,333 | 15,349,094 | -0.10% | 15,359,982 | -0.03% |

Both options are at noise level (<1.5%, and under 8192 both measure faster than baseline). The 441-block opt1 +1.42% is the scan of 441 floats against 731 us of FFT work — not material.

**Recommendation: option 1.** It is the only one that protects all stage state, it keeps the no-silent-modification rule, and the cost is negligible. Option 2's only advantage — the chain keeps producing output — is exactly the silent-corruption behavior the house rule forbids.

Gorav wrapper: option 1 needs no wrapper counter change — the existing `record()` / `failedBlocks_` path already counts any negative return, so -3 is accounted. A comment-only "integration note (1ns-65)" was added to `wrappers/gorav/hushu_gorav.hpp` stating this; no behavioral wrapper edit.

## (c) Tests

`tests/cpp/test_nonfinite.cpp` (registered in the CMake test foreach): NaN, +Inf and -Inf injected in the first, middle and last block, live and offline. Asserts: return is -3, the passed block is bit-untouched (memcmp; NaN != NaN), and afterwards the same chain instance processes clean input to finite output (state not poisoned). `ctest`: **11/11 PASS** (ctest_rev8.log).

## Edit scope

`src/core/api.cpp` (guard, both entry points), `include/hushu/hushu.h` (-3 docs), `tests/cpp/test_nonfinite.cpp` (new), `CMakeLists.txt` (test registration), `wrappers/gorav/hushu_gorav.hpp` (comment-only integration note). Unified diff: rev7-to-rev8.diff (186 lines, 5 files). Whole changed files in files/. No allocation, alignment or delay changes.

## Deliverables

- hushu-v8-bridge-rev8.tgz (package, SHA256SUMS inside, verified from fresh extract + rebuild + ctest 11/11)
- returns/1ns-65/: this report, rev7-to-rev8.diff, files/ (whole changed files), grid_*.csv, ctest_rev8.log, executed log

secret scan: clean
