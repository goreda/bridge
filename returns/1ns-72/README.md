# Hushu v8

v8 is the production-core milestone: Hushu moves from per-version Python
scripts to one modular C++17 core behind a plain C ABI, built clean-room
(no GPL copying). v1-v7 stay frozen and are never touched by this tree.

Status labels for this delivery:
- **Built and tested on Linux** (portable FFT backend, all tests pass,
  bench run end to end through the C ABI).
- **Not built on macOS.** The Accelerate/vDSP backend is written behind the
  same FFT/vector layer (`HUSHU_USE_ACCELERATE`, default ON for Apple
  targets) but has not been compiled or exercised.
- **Not measured on the M1 Air.** Every timing number here is Linux-only.
  `bench/run_mac.sh` runs the identical build + bench on the baseline
  machine; those numbers are the pass/fail ones.

## Layout

- `include/hushu/hushu.h` — the C ABI. One interface for both wrappers and
  for Swift: create/destroy a chain from a config, process interleaved
  float32 blocks in place, report total lookahead delay, read detections
  for diagnostics.
- `src/core/` — chain (block processor with declared lookahead/latency,
  per-block reference side info), stage interface, module registry.
  Stages carry a capability flag: live (block in/out, causal) or pre-pass
  (whole file). The live path never runs a pre-pass stage.
- `src/stages/` — the ported modules:
  - `hit_detect` — the HD causal hit detector (whitened, floor-relative,
    robust z-score thresholds; false-fire-free on loud flat hiss).
  - `transient_restore_hd` — live transient restore driven by the HD
    detector (2048 frames lookahead, 46.4 ms at 44.1 kHz, reported).
  - `v7` — the frozen v7 line as a pre-pass stage (NMF hiss reduction with
    measured noise term, copy-consistent SBR masking).
- `src/dsp/` — thin FFT/vector layer (vDSP on Apple, portable radix-2
  elsewhere), Butterworth bandpass design, scipy-compatible STFT, WAV IO.
- `tools/hushu_export.cpp` — offline whole-file runner: any work through
  Hushu to a clean copy (`hushu_export in.wav out.wav --chain ...`).
- `wrappers/mpv/af_hushu.c`, `wrappers/gorav/hushu_gorav.hpp` — the two
  thin wrapper shells, developed in parallel, neither ahead of the other.
  Both wrap the same C ABI; neither holds DSP.
- `bench/` — the v8 core bench. Every measurement runs through the C ABI;
  the Python harness (`research/`) is kept only as the reference oracle.
- `tests/` — C++ unit tests plus Python parity tests against the frozen
  reference.
- `research/` — the frozen Python research layer (hushu_lab harness and
  vendor/hushu-v7), the oracle for the parity tests and bench.

## Build and test (Linux)

```
cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build
cd build && ctest --output-on-failure
cd .. && python3 tests/python/test_parity.py        # needs numpy/scipy
python3 bench/core_bench.py --clips CLIPS_DIR --out bench/out
```

## Measured on this delivery (Linux-only)

- Parity with the Python reference: v7 at 129-138 dB SNR on the bench
  inputs; the v7+TRHD chain reproduces the oracle bench table exactly
  (attack peak -0.43/-0.6/-0.03/-0.64 dB per class synthetic, -0.45 dB
  Alizadeh, -1.87 dB Pirniyakan; gap hiss = v7 +/- 0.0 dB).
- Live transient restore stage: 3.2% of one core at 5 ms blocks, 4.6% at
  10 ms blocks (Xeon 2.6 GHz, measured before rev7, pending re-bench on the
  current core; Linux-only, not a pass/fail number).

## Rules carried from the v8 plan

- Every parameter comes from the recording's own data; nothing is tuned to
  one concert.
- A method enters the live path only by measurement on the baseline
  machine; over-budget stages drop to the first-open pre-pass.
- Licence rule: commercial product; no GPL/AGPL/non-commercial code.
  Candidates are read from papers and rewritten clean-room.
- Stereo: the core processes N channels; the HD detector decides on the
  channel mean and applies one shared bump to all channels (documented as
  the current Proposal; the plan's stereo question stays open).

## Changelog

- rev10 (1ns-71): hit_detect onsets are now schedule-invariant; onsets
  reported within 35 ms after a history shift were up to about 23 ms late
  in rev6 to rev9. Audio output is bit-identical to rev9.
