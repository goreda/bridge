# 1ns-61 REPORT: pre_ms clip-free bound + guard (transient_restore_hd)

Executor: 1ns task agent, 2026-12-08 (UTC), Linux (g++ 11.4.0 -O2 -std=c++17).
Packet: 1ns-61 (bridge desk round 23). The packet names base hushu-v8-bridge-rev5-desk1.tgz (sha256 e1cac723...), a desk comment-only variant we do not have; per the packet's own note the difference is comment-only, so the base used is our rev5: hushu-v8-bridge-rev5.tgz, sha256 cc10480a30b278cd18a3ac059fbdb1cf9ae854c5ae098f9bd0f19e5d777f9c93 (verified). No measured number changed. No audio.

Edit scope kept: src/stages/transient_restore_hd.cpp (guard only) + tests/cpp/test_tr_pre_limit.cpp (new) + CMakeLists.txt (test registration). No allocation structures, no alignment code, no wrapper.

## (a) The bound, from source

A bump is scheduled at start = t_on - pre (transient_restore_hd.cpp:153). Samples before the emission horizon of the block carrying the detection were already emitted, so bump writes there are dead and lost; horizon = clock_ - 2048 (:162; the literal 2048 is the declared lookahead, lookaheadFrames() at :23). The clip is impossible for every phase, block size and rate iff pre <= 2048 + min(t_on - clock_):

| term | value | source |
|---|---|---|
| emission lookahead | 2048 | src/stages/transient_restore_hd.cpp:162 (literal), declared at :23 |
| earliest detection frame end | clock_ + 1*hp (si >= 1) | src/stages/transient_restore_hd.cpp:132, :138 |
| hop hp | 128 | src/stages/hit_detect.hpp:35 (HitDetector default), read at transient_restore_hd.cpp:44 |
| max refine lookback | (int)(0.035*sr) | src/stages/hit_detect.cpp:46; applied at transient_restore_hd.cpp:139,148 (t_on >= t_frame_end - refine_back) |

pre_max(sr) = 2048 + 128 - (int)(0.035 * sr) = 2176 - (int)(0.035 * sr)

| rate | (int)(0.035*sr) | pre_max (samples) | pre_max (ms) |
|---|---|---|---|
| 44100 | 1543 | 633 | 14.354 |
| 48000 | 1680 | 496 | 10.333 |

The code DISAGREES with 632, by one sample: 0.035*44100 = 1543.5 and the C++ cast truncates to 1543, so the true bound at 44.1 kHz is 633 samples, not 632. My 1ns-59 claim used 1544 (rounded); the derivation above is from the code constants and supersedes it.

Rate caveat (flagged for the desk): the bound shrinks with rate; at sr >= 62172 Hz it is <= 0 (96 kHz: -1184), i.e. at very high rates no pre_ms is provably clip-free and the guard below refuses every pre_ms there, including the default. 44.1/48k are unaffected.

## (b) The guard

In TransientRestoreHD::init (the first point where the sample rate is known; the constructor and the registry parse do not have it), before any bump-sized allocation:

    int64_t pre_bound = 2048 + hp_ - det_->refine_back;
    if ((int64_t)pre > pre_bound) throw std::runtime_error(... "transient_restore_hd: pre_ms %g above limit %g ms (%lld samples at %d Hz)" ...);

Refused exactly like other config errors: the exception reaches hushu_chain_create's catch and create returns null; C++ callers get the text naming the parameter (pre_ms) and the limit (value in ms and samples at the rate). No silent clamp; pre_ms 0..bound take the identical code path as rev5 (the guard is a comparison that does not trigger).

## (c) Tests (logs/)

- ctest: 10/10 pass (ctest.log, EXECUTED): the 9 from rev5 plus test_tr_pre_limit, which checks: 44.1 kHz - default, 0, 10 and 14.37 ms accepted (14.37 -> 633 samples, at bound), 14.38 (634) and 15 and 50 refused; 48 kHz - 10.35 accepted (496, at bound), 10.36 refused (497); the C++ error text names pre_ms and the 633-sample limit; a 20-block run at the bound completes.
- Differential (diff_hashes.txt, EXECUTED): pre_ms 0..14 in 1 ms steps (integer ms within the 633-sample bound) x the three 1ns-58 classes, stage driven directly on the exact 1ns-58 signal (block 441, processed = hiss, reference = hiss + hits), one driver source (logs/drv_pre_diff.cpp) compiled against the rev5 and rev6 trees: 45/45 outputs bit-identical (per-config sha256 of both builds in the log, e.g. class=2 pre_ms=10: both 3e91070699624e923397eb85290cb1e69b446b0e37c4bd564450846dca6732e0; all 45 rows MATCH).

NOT_RUN: Swift/macOS, M1 numbers, listening, rates other than 44.1/48k for the guard boundary.

secret scan: clean
