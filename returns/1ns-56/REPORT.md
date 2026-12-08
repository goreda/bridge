# 1ns-56 REPORT: TR reference alignment in hit_detect;transient_restore_hd

Executor: 1ns task agent, 2026-12-08 (UTC), Linux (g++ 11.4.0, cmake, python3.10).
Packet: packets/dia-20261207-1415/1ns-56/TASK.md at bridge head 41d06e6b (clone head verified, EXECUTED).
Base: hushu-v8-bridge-rev3.tgz, sha256 203020d3812ea1f199b691ade7259ec28265807c3692fbb871152833c062a239 (verified, EXECUTED). The packet names rev2; rev3 (G1049, the 1ns-54 return) edits the same source files, so rev3 is the base and bit-identity is compared against rev3, as instructed.
Result package: hushu-v8-bridge-rev4.tgz, sha256 d3b536058ecd3a64d98a9fea8c0e1efcf0e5d878919a569cdd04b21c1f53f618, 100564 bytes. SHA256SUMS regenerated (79 files), sha256sum -c from a fresh extract: 0 failures (EXECUTED). No pyc, no audio, no measured number changed.

## The fix (src/core/chain.hpp, src/core/chain.cpp only, plus tests)

The chain now keeps a reference delay line per channel (the last
delay_ + block_frames input samples, where delay_ is the summed lookahead
of the live stages). Each live stage gets, as ctx.reference, the chain
input delayed by the sum of the lookaheads of the live stages BEFORE it -
derived from Stage::lookaheadFrames(), no literal. The first live stage
still gets the undelayed input, so single-stage chains are unchanged.
The same alignment is applied in process_offline (zero-padded before the
stream start), so live and offline agree. The delay line is sized in
finalize() (create time); process() only memmoves - the zero-allocation
property from 1ns-54 is preserved (below).

Changed files: src/core/chain.hpp, src/core/chain.cpp, CMakeLists.txt,
plus new tests/cpp/test_ref_alignment.cpp (ctest), tests/cpp/probe_common.hpp
and tests/cpp/probe_tr_alignment.cpp (from the 1ns-55 return, behind
HUSHU_BUILD_PROBES, default OFF). No other sites touched.

## Done-criteria logs (logs/)

1. ctest: 7/7 pass (the 6 from rev3 plus the new test_ref_alignment)
   (ctest.log, EXECUTED).
2. Single-stage outputs bit-identical to the pristine rev3 build
   (hushu_export, 12 s synthetic signal, bit_identity.log, EXECUTED):
   - transient_restore_hd: both 9e017056d2206624b77a97ca203ec2c2e775df5a5e973af5885130a0bea8ed03
   - hit_detect:             both 9e017056d2206624b77a97ca203ec2c2e775df5a5e973af5885130a0bea8ed03
   - v7;transient_restore_hd (default): both 8dcfe98e0433755d2374b205d2f2e58d070dc3f97b3dfcb9df6291114a8f0abe
     (also identical to the 1ns-54 output of the same chain and signal)
3. Regression test (test_ref_alignment, in ctest): standalone TR delay
   2048, residual 0; hit_detect;transient_restore_hd delay 4096 (the
   reported lookahead sum), max residual 0 exactly (was 0.0721).
4. probe_tr_alignment before/after (probe_tr_alignment_before_after.log,
   EXECUTED): before 0.0720859 max residual, 4928/220500 samples above
   1e-6 (reproduced the 1ns-55 finding to the digit); after, 0 residual,
   0 samples. Probes stay behind HUSHU_BUILD_PROBES, default OFF.
5. Zero allocation: test_noalloc rerun on the fixed code, which exercises
   the two-stage chain: 0 allocations over 1000 blocks after warm-up
   (noalloc.log, EXECUTED).

NOT_RUN: macOS/Accelerate build (Linux-only box), any M1 Air number,
listening. Behaviour on the d1/d2 rows (pre_ms, block-size frame grid) is
unchanged; those rows are separate.

secret scan: clean
