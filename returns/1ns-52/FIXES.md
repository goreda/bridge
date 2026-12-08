# 1ns-52 FIXES: corrections to G1037 (hushu-v7.1) and G1038 (hushu-v8 bridge)

Executor: 1ns task agent, 2026-12-08 (UTC), Linux (g++ 11.4.0, python3.10).
Base inputs (sha256 verified before work, EXECUTED):
- G1037 hushu-v7.1-c0127ff6.tgz = 0ee495adba7f156520a9f74c2143972792cef756ba6c483ff1f197598b28b060 (match)
- G1038 hushu-v8-bridge-32549cd7.tgz = 9dde194913e0940e5218b1494f406dba4dc9ad3aa21a381af7efa2014218ffd4 (match)
Packet: packets/dia-20261207-1415/1ns-52/TASK.md at bridge head 942d2767268125634f7bcb080f574a6a37479274 (clone head verified, EXECUTED).
No measured number changed. No audio added. No push. No held files.

## Corrected packages

| package | sha256 | bytes |
|---|---|---|
| hushu-v7.1-rev1.tgz | f8015a051d66fbfadfd0dd09f54d07991c11d3e81301971cad16360263661d5c | 56767 |
| hushu-v8-bridge-rev1.tgz | dcaeececd910308c834a0332c476c3883b70781f2c16f4b94073193a81b9145f | 94785 |

Both regenerated SHA256SUMS verified with `sha256sum -c` from a fresh
extract: every listed file OK, 0 failures (EXECUTED).

## Items

(1) v7.1 pyc caches - EXECUTED. Removed `hushu_lab/__pycache__/` and
`hushu_lab/bench/__pycache__/` (3 .pyc files). SHA256SUMS regenerated.
v7.1 `hushu_lab/` and v8 `research/hushu_lab/` are again file-identical
(both got the same run_bench.py fix, see (6)).

(2) v7.1 README wording - EXECUTED, per PACKAGE-CHECK:
- a4: now says the 3 frames smooth the noise-floor power estimate
  (5 bins x 3 frames) and that the gain itself is not smoothed over frames.
- a7: now says transient_restore passes synthetic loud/medium/ghost within
  the 0.5 dB rule and that the roll class at -0.76 dB is outside it.
- a10: now "15.0-18.7% of a core for the chain incl. v7 (v7 alone 7.6-12.0%)".
- a12: now attributes pirniyakan -0.47 dB to nmf_perc+TR(batch) and states
  nmf_perc alone is -2.60 dB.
- a24: now states that a no-argument run_mac.sh writes a synthetic-bed-only
  table and that the shipped results.md/results.csv were produced WITH the
  owner's two clips (real-hiss bed), so a no-argument run does not
  reproduce them.

(3) results_combined.md rows a17/a18 - EXECUTED in both packages
(v7.1 results_combined.md and v8 docs/results_combined_oracle.md, which
were byte-identical and got identical edits):
- The module-order recommendation now carries the owner's ear rejection of
  bt_block (2026-12-08, audible distortions on pirniyakan, reference only,
  not default) next to the recommendation, and the "Suggested v8 order"
  line in the same file no longer names bt_block as a pre-pass option.
- a18: cost ratio corrected to "about 2x cheaper than v7 alone
  (4.7-5.2% vs v7_core 7.6-12.0%)"; the 8.5-13.2% range is now identified
  as v7+TR(batch).
- Also in the same file: the LIVE-layer item repeated the a10 range, so it
  now reads "15.0-18.7% of a core for the chain incl. v7 (v7 alone
  7.6-12.0%)" (same row a10, second occurrence).

(4) +38 dB pops (a14) - EXECUTED: marked unmeasured. Searched both
packages and the lab's working repo: the only occurrence of the figure was
the README claim itself; no source file exists to cite. The README now
says the figure is from an earlier research run, is not preserved in any
file in the package, and is unmeasured as far as the package is concerned.

(5) v8 wrappers/gorav/hushu_gorav.hpp - EXECUTED. Added `#include <cstddef>`.
`g++ -std=c++17 -fsyntax-only` passes on a file that only includes the
header; log: logs/gorav_header_compile.log.

(6) ms_per_10ms_block unit - EXECUTED.
- Harness: hushu_lab/bench/run_bench.py wrote seconds for the two
  timing-only rows (missing x1000). Fixed in both packages; py_compile OK.
  The v8 core bench (bench/core_bench.py) already reports ms and is
  untouched.
- Shipped v7.1 results: the two timing-only rows carried 0.0001/0.0002
  (seconds, precision lost in rounding). Corrected to 0.133/0.155 ms,
  derived from the same rows' pct_one_core (ms per 10 ms block =
  pct_one_core x 0.1). This is the one place a shipped cell value changed;
  it is a unit correction of a labelling defect, not a new measurement,
  and results.md now carries a note saying exactly this.

## Rows from PACKAGE-CHECK left open (with reason)

1. (b) vendor/hushu-v7 vs the frozen v7, byte equality - NOT_RUN:
   prerequisite is the frozen v7 tree or its recorded hashes; present in
   neither the packages nor the bridge clone.
2. a6 v7 CLI run on a wav - NOT_RUN: no audio in the package.
3. a11 "stroke-class estimator broken (unused)" - NOT_RUN: assertion only;
   no test in the package exercises it.
4. a19 diff_probes ranking claim - NOT_RUN: needs the pirniyakan clip and
   candidate outputs.
5. a22 line-wide "no licensed third-party captures" - NOT_RUN: beyond
   package scope.
6. (c) 9 of 11 shipped results.csv rows not reproducible - NOT_RUN:
   prerequisite is the owner's two clips and the real-hiss bed.
7. (d) v8 core_bench.py bench, SBR parity (HUSHU_CLIPS), Accelerate/vDSP
   build, mpv wrapper build, Swift callability - NOT_RUN: prerequisites
   are the clips, macOS, the mpv source tree, and a Swift toolchain.
8. (d) v8 README "reproduces the oracle bench table exactly" is loose on
   pirniyakan e20 (-1.64 oracle vs -1.6 core csv) - not in 1ns-52 scope;
   a wording or data check is still owed.
9. (d) results_core core rows show 33-40% of one core vs the Python
   chain's 15-19% on the same box, not mentioned in the v8 README - not in
   1ns-52 scope; left open.
10. Checker "Not done" items 5-6 (line-by-line compares, vendor
    selftest/repro scripts) - not requested by 1ns-52; unchanged.

secret scan: clean
