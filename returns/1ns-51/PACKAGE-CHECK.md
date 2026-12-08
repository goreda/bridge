# 1ns-51 PACKAGE-CHECK: second-reader claim check of Hushu v7.1 (G1037) and v8 bridge package (G1038)

Reader: 1ns task agent, 2026-12-08 (UTC). Bridge clone head 88d86f2905fde7ed042007f0bc8eb56663addeb8. Nothing was listened to. No sound-quality claim is made anywhere. No push. Held files not opened.
Labels: EXECUTED = I ran it on Linux (Python 3.10.12, numpy 2.2.6, scipy 1.15.3, g++ 11, cmake, 2 cores). NOT_RUN = not run, prerequisite named. READ = checked by reading text/code only.

## 0. Inputs

| file | expected sha256 | actual sha256 | result |
|---|---|---|---|
| hushu-v7.1-c0127ff6.tgz | 0ee495adba7f156520a9f74c2143972792cef756ba6c483ff1f197598b28b060 | 0ee495adba7f156520a9f74c2143972792cef756ba6c483ff1f197598b28b060 | match (EXECUTED) |
| hushu-v8-bridge-32549cd7.tgz | 9dde194913e0940e5218b1494f406dba4dc9ad3aa21a381af7efa2014218ffd4 | 9dde194913e0940e5218b1494f406dba4dc9ad3aa21a381af7efa2014218ffd4 | match (EXECUTED) |

## (b) SHA256SUMS and vendor equality

| check | verdict |
|---|---|
| v7.1 `sha256sum -c SHA256SUMS` (45 lines listed) | EXECUTED: all OK, 0 failures. Only SHA256SUMS itself is unlisted (normal). |
| v8 `sha256sum -c SHA256SUMS` (75 lines) | EXECUTED: all OK, 0 failures. Only SHA256SUMS itself is unlisted. |
| v7.1 SHA256SUMS lists three `__pycache__/*.cpython-310.pyc` files (hushu_lab/__pycache__/__init__, bench/__pycache__/__init__, bench/__pycache__/diff_probes) | Discrepancy (minor, our own packaging): stray compiled caches are in the package and hashed. The README says nothing about them. Other stage modules have no cache, so the set is partial. v8 has no pyc. |
| vendor/hushu-v7 in v7.1 vs vendor under research/vendor/hushu-v7 in v8, `diff -r` | EXECUTED: identical, every file. |
| hushu_lab (v7.1) vs research/hushu_lab (v8), `diff -r` | EXECUTED: identical except the three pyc caches present only in v7.1. |
| docs/results_combined_oracle.md (v8) vs results_combined.md (v7.1) | EXECUTED (cmp): identical. |
| vendor/hushu-v7 equals the FROZEN v7 file by file | NOT DONE. The bridge clone (26192 files) contains no frozen v7 copy: no hushu_v7.py anywhere, and the hash 2f37bae3...e5a (v7.1 vendor hushu_v7.py) appears in no other bridge file. I can only say the two packages agree with each other and with their own SHA256SUMS. "Byte-identical to the frozen v7" (README, CHANGELOG, vendor/README.txt) is NOT_RUN: prerequisite is the frozen v7 tree or its recorded hashes. |
| vendor/hushu-v7/CHANGELOG.md says v7 includes `research/` scratch scripts | READ: consistent with vendor/README.txt, which says this variant omits research/. Not a discrepancy. |
| "No audio files in this package" | EXECUTED (find *.wav, *.flac): none in either package. |

## (a) README / CHANGELOG claims against file text (v7.1)

Verdicts: OK = matches file text; WORDING = true in substance but loosely stated; NOT_SUPPORTED = no file in the package backs the number; STALE = contradicted by another file in the same package; NOT_RUN = needs inputs not in the package.

| # | claim (source) | checked against | verdict |
|---|---|---|---|
| 1 | Names `hushu_lab/stages/base.py`, `hushu_lab/bench/`, `diff_probes.py`, `run_bench_combined.py`, `results.md`, `results_combined.md`, `vendor/hushu-v7` (README) | file list | OK, all exist |
| 2 | Stages transient_restore, hit_detect, transient_restore_hd, nmf_perc, streaming_nmf, transient_restore_causal, bt_block, mr_merge, tr_recon, tt_split, layer_router exist (README, CHANGELOG) | file list | OK, all 11 stage files present (plus split_common, hiss_common, v7stage) |
| 3 | v7 settings: N=4096, hop 1024, K=48, noise x1.5, 2nd-percentile floor, floor -35 dB (README) | vendor hushu_v7.py lines 27-30 (N,HOP=4096,1024; K=48; LAM_MULT=1.5; PCT=2; DEFAULT_FLOOR_DB=-35.0) | OK |
| 4 | "3-frame gain smoothing" (README, DEFAULT section) | hushu_v7.py: TSM=3 smooths the noise-floor power (5 bins x 3 frames) before the percentile; the only gain smoothing is 3-bin over frequency in the SBR step. vendor README says "power smoothed over 5 bins x 3 frames" | WORDING: the 3 frames smooth the noise-floor estimate, not the gain. Gain is not smoothed over frames. |
| 5 | `--sbr auto` default; output level matched to the input (README) | hushu_v7.py: `--sbr` default 'auto', `match_rms` default True | OK |
| 6 | Run command `python3 vendor/hushu-v7/hushu_v7.py input.wav output.wav` | EXECUTED indirectly only through the bench; the CLI itself on a wav was not run for v7.1 | NOT_RUN (no audio in package; arg parser present, READ) |
| 7 | transient_restore: "Passes synthetic + alizadeh; pirniyakan attack still -1.85 dB" | results.csv / results_combined.md: v7+TR(batch) synthetic peaks -0.12/-0.08/-0.34/-0.76 (ghost -0.34), alizadeh -0.23, pirniyakan -1.85 | OK on the numbers. "Passes" uses the 0.5 dB rule from results_combined.md; synthetic roll class is -0.76, which is outside 0.5. WORDING: "passes synthetic" holds for loud/medium/ghost, not roll. |
| 8 | hit_detect + HD: "pirniyakan gap 0.0 vs +12.09 dB" for the old causal variant | results.csv / results_combined.md: TRCausal gap +12.093, TRHD 0.0 | OK |
| 9 | HD "46 ms lookahead" | lookahead_ms 46.4 in both result files | OK |
| 10 | HD "Python cost ~10-18% of a core" | results_combined.md v7+TRHD pct_one_core: 18.73, 15.03, 18.35 (this is incl. v7; v7_core alone is 7.6-12.0) | WORDING: measured range for the chain is 15.0-18.7; "10" is not a number in any file. results_combined.md says "~10-18% incl. v7". |
| 11 | "Stroke-class estimator broken (unused)" | results_combined.md says the same; no test in package exercises it | NOT_RUN (assertion only; no run in package) |
| 12 | nmf_perc "Best v7-line attack (pirniyakan -0.47 dB)" | -0.47 is nmf_perc+TR(batch). nmf_perc alone on pirniyakan is -2.60 (results_combined.md) | WORDING: the number belongs to nmf_perc+TR, not nmf_perc. |
| 13 | nmf_perc defect: "gap +0.7 dB on pirniyakan" | results_combined.md gap 0.7 | OK |
| 14 | nmf_perc defect: "pops up to +38 dB local" | grep of every text and py file in the package: no +38 and no per-pop table. diff_probes.py (probe A) could measure it but needs real audio | NOT_SUPPORTED: no file in the package carries this number; NOT_RUN (needs the pirniyakan clip). |
| 15 | streaming_nmf "fails ghost hits (-6.8 dB synthetic)" | results_combined.md ghost peak -6.84 | OK. "fast enough on Linux": 3.97-4.63% of a core, OK |
| 16 | bt_block "passed every bench metric", REJECTED BY EAR (owner) | results_combined.md bt_block passes attack all inputs; the ear verdict is the owner's, not checkable | OK for the bench part; ear part is not checkable |
| 17 | results_combined.md "Module-order recommendation" names bt_block "the best measured base" | README and CHANGELOG say bt_block is rejected by ear and not default | STALE: results_combined.md (and the identical v8 docs/results_combined_oracle.md) still recommend bt_block first, with no rejection note. Our own file; a reader who opens only that file gets the opposite message. |
| 18 | results_combined.md: bt_block "~3x cheaper than v7 (4.7-5.2% vs 8.5-11.7%)" | same table: v7_core is 7.62-11.96%; 8.49-13.16% is v7+TR(batch) | WORDING / internal mismatch (our own file); ratio about 2x for v7_core |
| 19 | diff_probes "four probes A-D"; "On pirniyakan these rank v7+TR cleanest, HD close, flag bt_block and nmf_perc" | diff_probes.py has the four probes (READ). The ranking result is in no results file | NOT_RUN: needs the pirniyakan clip and candidate outputs; no run log in package |
| 20 | "All timings in this package are Linux-only" | results.md and results_combined.md headers say Linux VM Xeon 2.60 GHz, 2 cores; v8 timings same | OK |
| 21 | results.md header: "(NOT an M2)" vs README baseline "M1 Air profile" | text | OK, not a conflict (different machines named; baseline is the M1 Air) |
| 22 | "No licensed third-party captures anywhere in the line's public artifacts" | package has no audio; a package-wide statement about the line is beyond what I can check | NOT_RUN (out of scope for this package) |
| 23 | CHANGELOG "Merged modular bench harness (stage contract, block runner with ring-buffer lookahead, semi-synthetic hit set, per-class metrics, per-block cost)" | base.py, runner.py, synth.py, metrics.py exist (READ) | OK |
| 24 | README "`./run_mac.sh` (semi-synthetic set, no audio needed)" and "results so far: results.md" | run_mac.sh with no args EXECUTED (twice): runs, writes results.csv/md with synthetic bed only. The shipped results.md/results.csv were produced with real clips and the real-hiss bed (see (c)) | WORDING: results.md is not what `./run_mac.sh` with no args writes; needs the owner's clips. The README does explain the clip arguments, but does not say the shipped table came from them. |
| 25 | CHANGELOG "supersedes the name v7.1" | text only | OK (no content check possible) |
| 26 | run_mac.sh end text "Send them back for comparison" | text | OK |

## (c) results.csv: shipped vs my Linux runs

Command: `sh run_mac.sh` in two separate fresh unpack copies, run one after the other, no arguments (EXECUTED, both rc=0, 7 s each). The 2 runs are deterministic for every quality column (identical to the last digit); only timing columns move. Noise from the two runs: pct_one_core 0.04-0.70 points, total_s 0.002-0.16 s, block_p95_ms 0.0019-0.008 ms.

Because no clips are in the package, my runs contain 5 rows: the synthetic set on the default fully synthetic white bed (-55 dBFS), and the two timing-only rows. The shipped file has 11 rows built on real clips plus a real-hiss bed. Rows cannot be matched by name; 9 of 11 shipped rows are not reproducible from the package alone.

Shipped rows with a counterpart in my runs (timing-only rows):

| shipped row (input / method) | column | shipped | my run 1 | my run 2 | run-to-run noise | verdict |
|---|---|---|---|---|---|---|
| timing-only / TransientRestoreCausal stage only (5ms blocks) | block_p95_ms | 0.1074 | 0.1275 | 0.1355 | 0.008 | DIFF (+0.02) larger than noise |
| same | pct_one_core | 1.33 | 1.76 | 1.72 | 0.04 | DIFF (+0.43) |
| same | total_s | 0.607 | 0.456 | 0.454 | 0.002 | DIFF (-0.15) |
| same | ms_per_10ms_block | 0.0001 | 0.0002 | 0.0002 | 0 | within rounding; see unit note |
| timing-only / TransientRestoreCausal stage only (10ms blocks) | block_p95_ms | 0.2196 | 0.2792 | 0.2811 | 0.0019 | DIFF (+0.06) |
| same | pct_one_core | 1.55 | 1.95 | 1.95 | 0.00 | DIFF (+0.40) |
| same | total_s | 0.669 | 0.504 | 0.506 | 0.002 | DIFF (-0.16) |
| same | ms_per_10ms_block | 0.0002 | 0.0002 | 0.0002 | 0 | same |

Unit note (found in both shipped and my runs): for these two rows `ms_per_10ms_block` is 0.0001-0.0002 while `pct_one_core` is 1.33-1.95 %, which on a 10 ms block means about 0.13-0.20 ms. The column looks like seconds, not ms, for timing-only rows. The v8 core bench reports 0.3182/0.4598 ms for its stage, in ms. Defect in our harness output, not in the numbers of the other rows. The differences above are machine/load differences, not logic; nothing quality-related in these rows.

Shipped rows with no counterpart (NOT_RUN: prerequisite = the owner's clips and the real-hiss bed):

| shipped input / method | key shipped numbers (as shipped) | verdict |
|---|---|---|
| synthetic-hits+real-hiss / v7_core | SDR -6.92, ghost peak -9.94, gap 0.0, 11.98% core | NOT_RUN |
| synthetic-hits+real-hiss / v7+TransientRestore(batch) | SDR -6.9, ghost -0.34, 13.25% | NOT_RUN |
| synthetic-hits+real-hiss / v7+TransientRestoreCausal(10ms) | SDR -6.99, ghost -0.76, 13.69% | NOT_RUN |
| alizadeh-real / v7_core | peak -3.92, e20 -2.66, 9.5% | NOT_RUN |
| alizadeh-real / v7+TR(batch) | peak -0.23, e20 -0.46, 10.46% | NOT_RUN |
| alizadeh-real / v7+TRCausal(10ms) | peak -2.24, e20 -1.67, gap 0.31, 11.16% | NOT_RUN |
| pirniyakan-real / v7_core | peak -3.85, e20 -2.15, 12.38% | NOT_RUN |
| pirniyakan-real / v7+TR(batch) | peak -1.85, e20 -1.09, 13.35% | NOT_RUN |
| pirniyakan-real / v7+TRCausal(10ms) | peak -2.5, e20 -1.84, gap 12.093, 14.03% | NOT_RUN |

My own synthetic-bed rows, for the record (both runs; quality columns equal in both):

| my row (input synthetic-hits+bed) | SDR | ghost peak | loud peak | gap vs v7 | pct core run1 / run2 | total_s run1 / run2 |
|---|---|---|---|---|---|---|
| v7_core | 6.08 | -33.82 | -7.5 | 0.0 | 17.0 / 17.69 | 4.08 / 4.245 |
| v7+TransientRestore(batch) | 4.37 | -33.82 | -0.21 | 0.0 | 18.41 / 19.1 | 4.42 / 4.583 |
| v7+TransientRestoreCausal(10ms) | -5.8 | -1.32 | -0.85 | 0.0 | 19.11 / 19.75 | 4.587 / 4.74 |

These are not comparable to the shipped synthetic rows (different bed: white bed vs real hiss), so no pass/fail on them. A ghost peak of -33.82 dB for v7_core and TR(batch) on this bed is unlike the shipped -9.94 / -0.34; I did not investigate why (bed difference is the likely cause, unverified). Timings here are higher than the shipped ones (17-19% vs 12-14% for the same methods), another sign that the machine differs; I did not measure beyond that.

## (d) v8 parts: EXECUTED vs source only

"Built or run by anything in the package" = referenced by CMakeLists.txt, bench/run_mac.sh, or the test scripts. My own Linux runs are listed separately.

| part | wired into the package's build/run? | my Linux result | label |
|---|---|---|---|
| C++ core (src/core, src/dsp, src/stages, include/hushu/hushu.h) | Yes: `hushu` shared library target in CMakeLists.txt; run_mac.sh builds it | EXECUTED: `cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build -j2` built clean; `ctest` 5/5 passed (test_fft, test_filters, test_wav, test_chain, test_detector); tests/python/test_parity.py: v7 parity SNR 137.6 dB (max diff 4.47e-08), v7+TRHD 137.1 dB (5.96e-08), 0 false fires on identical hiss in both implementations; FAILURES 0 | EXECUTED |
| Offline runner tools/hushu_export.cpp | Yes: `hushu_export` target (HUSHU_BUILD_TOOLS default ON) | EXECUTED: ran `hushu_export t.wav out.wav --chain v7` on a 5 s synthetic noise wav I generated; wrote a 441044-byte output. Output content not examined. | EXECUTED (smoke test only) |
| C++ unit tests (5) | Yes: CMake `foreach(t ...)` + add_test | see above | EXECUTED |
| Bench bench/core_bench.py (+ run_mac.sh) | Yes: run_mac.sh calls it; it drives the C ABI | NOT_RUN: core_bench.py requires `--clips` with the two named real clips (clip-alizadeh-concert-input-40s-ebf9355c.wav, clip-pirniyakan-input-40s-f78b95fd.wav), which are not in the package; it fails with FileNotFoundError without them. Even the synthetic rows use the pirniyakan clip as bed source. bench/run_mac.sh also needs macOS Xcode tools (Accelerate path): NOT_RUN. | NOT_RUN (needs the clips; run_mac.sh needs a Mac) |
| Shipped bench/out/results_core.csv/md | n/a (shipped result) | NOT_RUN: cannot be reproduced without clips. Internal checks only: README numbers match the shipped csv (loud/medium/ghost/roll -0.43/-0.6/-0.03/-0.64 on synthetic TRHD; Alizadeh -0.45; Pirniyakan -1.87; stage-only 3.18% at 5 ms and 4.6% at 10 ms; parity 129.4/135.8/137.7 dB inside the README "129-138 dB"). Core rows show 33-40% of one core for v7 and v7+TRHD, versus 15-19% for the Python chain on the same Linux box (not mentioned in the README). | READ only |
| SBR parity on the Alizadeh clip (HUSHU_CLIPS branch of test_parity.py) | run_mac.sh runs it with clips | NOT_RUN: HUSHU_CLIPS not set; script printed "skipped SBR parity" | NOT_RUN (needs the Alizadeh clip) |
| Accelerate/vDSP backend (HUSHU_USE_ACCELERATE) | Only on Apple targets | NOT_RUN: not buildable on Linux. README says so itself. | NOT_RUN (needs macOS) |
| mpv wrapper wrappers/mpv/af_hushu.c | No: not in CMakeLists.txt, not in any script | NOT_RUN: `gcc -fsyntax-only` stops at the first include, `audio/aframe.h` (mpv source tree, not in package). Header says so itself. | NOT_RUN (needs mpv source tree and a meson entry) |
| gorav wrapper wrappers/gorav/hushu_gorav.hpp | No: not in CMakeLists.txt, not in any script, no test includes it | I compiled a 2-line file that only includes it: `g++ -std=c++17 -fsyntax-only` FAILS: line 31 `(size_t)` is unqualified and the header includes only <cstdint> and <vector>, so on g++ 11 / glibc `size_t` is not declared. A missing `#include <cstddef>` (or `std::size_t`) would fix it; I did not test the fix. | NOT_RUN by the package; my compile attempt EXECUTED and failed. Discrepancy: README/CHANGELOG describe the wrapper as a "thin wrapper shell"; they do not say it was never compiled, and it does not compile standalone on this toolchain. The Swift side was not tested (no Swift toolchain here). |
| Swift callability of the C ABI | n/a | NOT_RUN: no Swift in this environment | NOT_RUN |

### v8 README / CHANGELOG claims

| claim | verdict |
|---|---|
| "Built and tested on Linux (portable FFT backend, all tests pass, bench run end to end through the C ABI)" | Build and tests: EXECUTED, confirmed (5/5, parity pass). "bench run end to end": NOT_RUN by me (clips missing); only the shipped results_core.csv supports it. |
| "Not built on macOS ... not measured on the M1 Air" | consistent with everything I found |
| "Parity with the Python reference: v7 at 129-138 dB SNR on the bench inputs" | My synthetic-input run 137.6 / 137.1 dB sits inside the range; the 129.4 and 135.8 values need clips: NOT_RUN |
| "v7+TRHD chain reproduces the oracle bench table exactly" | READ: the oracle numbers in docs/results_combined_oracle.md (-0.43/-0.6/-0.03/-0.64; -0.45; -1.87) equal results_core.csv. "exactly" holds for those columns; e20 values were not compared by me (e.g. e20 pirniyakan v7+TRHD: oracle -1.64 vs core csv -1.6; alizadeh -0.58 in both; synthetic ghost e20 -1.7 in both). So "exactly" is slightly loose on the pirniyakan e20 (-1.64 vs -1.6, rounding or a real 0.04 dB gap, not resolved). |
| "Live transient restore stage: 3.2% at 5 ms blocks, 4.6% at 10 ms blocks" | matches results_core.csv (3.18, 4.6); NOT_RUN by me |
| "v7 ... init matched to the numpy seed-0 stream" (CHANGELOG) | the parity test passing at 137 dB is consistent with it; not separately checked |
| README lists `src/core/api.cpp`, registry, chain, stage, dsp files, tools, wrappers, bench, tests, research | OK, all present |
| "Stereo: HD detector decides on the channel mean and applies one shared bump to all channels" | NOT_RUN (no stereo test in package; test_chain/test_detector not read line by line) |

## Not done

1. vendor/hushu-v7 vs the frozen v7, file by file: no frozen v7 copy or recorded hashes in the bridge clone. Only package-to-package equality shown.
2. Reproducing any shipped real-clip row (9 of 11 rows of results.csv, results_combined.csv rows, results_core.csv): the clips are not in the packages.
3. diff_probes ranking claim and the "+38 dB pops" claim: need clips and candidate outputs.
4. v8 bench (core_bench.py), SBR parity on Alizadeh, Accelerate build, mpv wrapper build, Swift callability: prerequisites named in (d).
5. Not compared line by line: results_combined.csv in v7.1 against its .md; the e20 columns of results_core.csv against the oracle beyond the ones named above.
6. I did not run the v7 CLI on audio, did not run vendor tests/selftest_synthetic.py or tests/repro_alizadeh.py (the latter needs the Alizadeh recording).
7. Nothing was listened to; no claim about sound quality.

## Count of discrepancies found (including in our own work)

- Our own work: pyc caches listed in SHA256SUMS (b); "3-frame gain smoothing" wording (a4); results_combined.md bt_block recommendation not updated after the ear rejection (a17); bt_block cost ratio mismatch (a18); "+38 dB" number with no source in the package (a14); "10-18%" range (a10); nmf_perc -0.47 belongs to nmf_perc+TR (a12); results.md not what no-arg run_mac.sh writes (a24); ms_per_10ms_block unit problem in timing-only rows (c); gorav header does not compile standalone (d); README "exactly" loose on pirniyakan e20 (-1.64 vs -1.6) (d).

secret scan: clean
