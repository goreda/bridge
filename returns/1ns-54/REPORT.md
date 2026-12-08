# 1ns-54 REPORT: v8 live path obeys the real-time rule

Executor: 1ns task agent, 2026-12-08 (UTC), Linux (g++ 11.4.0, cmake, python3.10).
Packet: packets/dia-20261207-1415/1ns-54/TASK.md at bridge head f19fb3db (clone head verified, EXECUTED).
Base: hushu-v8-bridge-rev2.tgz, sha256 56644a3a248be3a5cd05f7ea1fef108c409147ce00680a6b217e661cf68dd6ad (verified, EXECUTED). The packet names rev1 (dcaeecec...); rev2 differs from rev1 only in the mac loader fixes (tests/python/test_parity.py, bench/core_bench.py, bench/run_mac.sh); the C++ is identical, so rev2 is the base. Bit-identity was checked against a pristine rev2 build, which equals rev1 for all C++.
Result package: hushu-v8-bridge-rev3.tgz, sha256 203020d3812ea1f199b691ade7259ec28265807c3692fbb871152833c062a239, 98039 bytes. SHA256SUMS regenerated (76 files), sha256sum -c from a fresh extract: 0 failures (EXECUTED). No pyc, no audio, no measured number changed.

## Fixes (all EXECUTED on Linux)

(a) No allocation in hushu_chain_process after create:
- Chain planes (in/ref) preallocated to block_frames in the ctor; process()
  resize()s within capacity and memcpy's the reference (chain.hpp/cpp).
  Fixes sites 2, 3.
- HitDetectStage and TransientRestoreHD per-block scratch (det_sig, bp, env,
  x, fr, spec, P, merged, dref, dout, env_in) preallocated in a new
  prepare(block_frames) hook the chain calls once from finalize()
  (stage.hpp, hit_detect, transient_restore_hd). Fixes sites 7-12, 29-33.
- FFT work buffers (cfft tmp, rfft/irfft full) preallocated in the FFT
  ctor (fft.hpp/cpp, portable backend; the vDSP branch already
  preallocates). Fixes sites 26, 27.
- TrailQ deque+multiset replaced by a fixed-size ring plus a sorted vector
  with capacity reserved at construction; push() never allocates and
  selection is index-identical to the old sorted multiset (sites 21, 22,
  23). First-call floor_/past_ setup now copies into preallocated buffers
  (site 18); the per-hop ref vector is a member (site 17).
- Detections store bounded at 4096 per stage (kMaxDetections), reserved at
  init; when full the OLDEST detection is dropped - documented in hushu.h
  (sites 13, 34).

(b) Oversize frames: Chain::process returns -1 and leaves the block
unprocessed; the throw is gone. hushu_chain_process now returns int
(0 ok, -1 bad args/oversize, -2 internal error) and wraps everything in
try/catch(...): no exception crosses the C boundary (sites 1, 5). The C
ABI return type changed void -> int; callers that ignore the result (both
wrappers, all tests) are unaffected; the gorav header was syntax-checked
against the new hushu.h (PASS).

(c) hushu_chain_create rejects block_frames < 32 (as before) and above the
strictest live stage's history capacity via a new maxBlockFrames(sr):
transient_restore_hd 8192 (conservative, independent of bump config;
history cap is 2048+8192+bump with base 2048 after a shift), hit_detect
2048+0.1*sr+4096 (10554 at 44.1 kHz). Sites 14, 38. History buffer sizes
themselves are unchanged, so shift timing and outputs are unchanged.

(d) hushu_chain_detections: thread rule documented in hushu.h (call from
the process thread or after it returns; concurrent calls are a data race;
no lock by design). Site 6.

hushu.h:10 claim updated to what the test shows: "No allocation and no
locks inside hushu_chain_process after the first (warm-up) block", with
the test named.

## Done-criteria logs (logs/)

1. ctest: 6/6 pass - the five existing cases plus the new test_noalloc
   (EXECUTED; ctest.log).
2. Python parity: v7+TRHD SNR 137.1 dB, max diff 5.96e-08 - unchanged to
   the digit (parity.log). Default chain output on a 12 s synthetic
   signal (hiss + tone + 7 hits) is bit-identical to the rev2 build:
   both outputs sha256 8dcfe98e0433755d2374b205d2f2e58d070dc3f97b3dfcb9df6291114a8f0abe
   (bit_identity.log).
3. Allocation counter (operator new/new[] override): create + 1 warm-up
   block, then 1000 counted blocks of the "hit_detect;transient_restore_hd"
   chain at 512 frames stereo with clicks: 0 allocations (noalloc.log).
   The same test verifies the create limits (8192/8193, 10554/10555) and
   oversize/null rejection. Registered as ctest case test_noalloc.
4. g++ -std=c++17 -O2: all 11 src/*.cpp compile clean (compile.log).

## Sites not fixed (kept verdicts, with reason)

| site | verdict | reason |
|---|---|---|
| 24 denormals (floor_ / SosFilter state decay, no FTZ) | NEEDS_CHECK kept | no flush-to-zero added; changing FP flags can change results and no denormal timing was measured. Candidate for a baseline-machine timing test. |
| 39 pre_ms above ~11.4 ms loses the bump head | NEEDS_CHECK kept | behaviour unchanged (silent head loss); default pre_ms is in range. Needs an owner decision (larger lookahead vs clamp), not a refactor. |
| 40 frame grid restarts at block end (n % 128 != 0) | NEEDS_CHECK kept | result-stability issue, not an RT-rule break; changing it alters outputs, which this packet forbids. |
| 41 hit_detect + transient_restore_hd in one chain: ctx.reference misaligned by 2048 | NEEDS_CHECK kept | pre-existing design question (delay sum is right, band-difference alignment is off in that config); changing it alters outputs. Flagged for a decision. |

NOT_RUN: macOS/Accelerate build (Linux-only box; the vDSP branch is
unchanged), ThreadSanitizer (not run, no claim), denormal timing.

secret scan: clean
