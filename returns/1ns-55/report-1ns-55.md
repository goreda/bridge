# 1ns-55 report (Linux, no audio, no Mac; all results EXECUTED on Linux Xeon 2.6 GHz unless marked)

Base: hushu-v8-bridge-rev2.tgz sha256 56644a3a248be3a5cd05f7ea1fef108c409147ce00680a6b217e661cf68dd6ad (rev2, not rev1 dcaeecec...; rev2 differs only in mac loader fixes). Core C++ `src/` untouched (diff -r against the input: identical, logs/src_diff.log). Existing 5 ctest tests still pass (logs/ctest_existing.log). No measured number was changed.

## Verdict table

| Item | Verdict | Evidence |
|---|---|---|
| (a) README "exactly" wording | DONE (edited) | Only one oracle cell differs: Pirniyakan e20 -1.6 (C++, `bench/out/results_core.csv`, 2 decimals so -1.60) vs -1.64 (Python, `docs/results_combined_oracle.md`), 0.04 dB. README now says "every cell but one" and names it. All attack-peak and gap cells match. |
| (b) CPU numbers paragraph | DONE (edited) | Added to README. 33-40%: C++ core rows (`results_core.md`; v7_core 33.25/35.77/33.84, v7+TRHD 38.35/40.41/37.89). 15-19%: Python v7+TRHD(10ms) rows in `results_combined_oracle.md` section A (18.73/15.03/18.35). Both Linux Xeon 2.6 GHz, 2 shared cores, whole-file time / duration. Same method: C++ is about 2x the Python on this box. Cause NOT measured; same-session not shown. Only numbers already in the package. |
| (c) TR reference alignment in hit_detect;transient_restore_hd | CONFIRMED | With no processing between input and TR, an aligned TR adds nothing. Standalone TR: output == input delayed 2048, max residual 0. hit_detect;TR: delay 4096, max residual 0.0721 (input peak 0.245), 4928 of 220500 samples differ by >1e-6, around the hits. Cause as in the review: ctx.reference is undelayed, the signal TR sees is delayed 2048 by hit_detect, so (ref - out) is shifted 2048. No fix applied. logs/c_tr_alignment.log |
| (d1) pre_ms above 11.4 ms | CONFIRMED (mechanism), threshold differs on this fixture | Stage driven directly, processed = 0.5*ref. margin = (t_on - pre) - (block_start - 2048); negative = bump head lands in already-emitted samples and is dropped from that part. 7-hit fixture: pre_ms 5 to 20: 0 lost heads at block 128/441/1024. pre_ms 30: 1 lost head per run (output vs expected up to 0.0043). pre_ms 40: 2 to 4 lost heads (up to 0.0167). At pre_ms 11.4 and 12 no loss: worst margin 573 and 546 samples. So the 11.4 ms figure is a worst-case bound (onset refined the full 35 ms back); this fixture first loses heads between 20 and 30 ms (zero-pre margin about 1075 samples = 24 ms). A real recording with a late-fired refined onset could lose at lower pre_ms. Not fixed. logs/d1_pre_ms.log |
| (d2) block sizes not a multiple of 128 | CONFIRMED | Same signal, 7 hits. 128/256/512/1024: identical detections (8). 160: 7 detections, 441: 8 but one hit moves 2.50698 to 2.52279 s and strengths change, 480: 6, 1000: 7. 100: 0 detections (block smaller than the 128 hop, no frame ever completes). Cause: each block re-anchors the hop grid, the n mod 128 remainder is skipped. Same for hit_detect and TR alone. Audio effect NOT_RUN (standalone passthrough audio is identical because correction is zero; an audible-difference test needs a processed signal in the chain, not run). logs/d2_block_size.log |

## Notes and gaps
- Fixture is synthetic hiss (deterministic LCG) plus 7 synthetic hits; no recorded audio. Detection counts on real material not run.
- d1 side observation, unexplained: at block 441 the output differs from the detection-built expectation by up to about 5e-5 on about 425 samples even for small pre_ms (128 and 1024: 0 differences). Not investigated.
- NOT_RUN: any macOS/Accelerate build, any M1 Air number, any listening.
- Added files: tests/cpp/probe_common.hpp, probe_tr_alignment.cpp, probe_pre_ms.cpp, probe_block_size.cpp; CMake option HUSHU_BUILD_PROBES (default OFF) builds them. They print findings and exit 0 (not in ctest). Rebuild: `cmake -B build -DHUSHU_BUILD_PROBES=ON && cmake --build build && ./build/probe_pre_ms`.
- Held files (Sensing.swift, Eyes.swift, photon-grain.lua, fonts, Tests/GrainReliability) not touched; no credentials.
- secret scan: clean
