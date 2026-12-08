# 1ns-57 REPORT: gorav wrapper failure handling

Executor: 1ns task agent, 2026-12-08 (UTC), Linux (g++ 11.4.0, cmake, python3.10).
Packet: 1ns-57 (bridge desk round 21), relayed by 1ns with the rev4 base attached.
Base: hushu-v8-bridge-rev4.tgz, sha256 d3b536058ecd3a64d98a9fea8c0e1efcf0e5d878919a569cdd04b21c1f53f618 (verified, EXECUTED).
Result package: hushu-v8-bridge-rev5.tgz (sha256 and size in the cover message). SHA256SUMS regenerated (80 files), sha256sum -c from a fresh extract: 0 failures (EXECUTED). No pyc, no audio, no measured number changed, no held files, no credentials.

## Changes (EDIT scope kept: wrapper + wrapper test + the two named constants)

- wrappers/gorav/hushu_gorav.hpp: the only behavioural edit.
  (a) process() now checks the hushu_chain_process return value. On -1/-2
  (and on the wrapper-side oversize guard, which records -1, the code the
  core would return) the PCM block is left completely untouched - the
  write-back loop runs only on success, so there is no float round trip on
  failure - and the failure is recorded in two host-readable plain-value
  counters: lastError() and failedBlocks(). Recording is two integer
  stores: no allocation, no locks, no printing. A later successful block
  clears lastError() to 0; failedBlocks() is cumulative.
  (b) The constructor rejects block_frames outside 32..8192 before calling
  the core, and a failed hushu_chain_create is distinguished from it:
  ok() stays false and the reason is readable as a plain value via
  createError() (kCreateOk=0, kCreateBadBlockFrames=1, kCreateFailed=2)
  plus createErrorText() for display. No logging anywhere in the wrapper.
  (c) ok(), prepassOnly(), delayFrames() unchanged.
- include/hushu/hushu.h: rev4 had no named limit constants (only prose),
  so the packet's conditional applies: added HUSHU_MIN_BLOCK_FRAMES 32 and
  HUSHU_MAX_BLOCK_FRAMES 8192, documented as the conservative cross-chain
  guard. Judgment call, flagged: the core per-stage history limit for
  hit_detect-only chains is 10554 frames at 44.1 kHz, so the wrapper guard
  rejects some block sizes the core would accept for those chains. That is
  what the packet specifies (32..8192); noted here so the desk can widen
  the constant later if a hit_detect-only gorav path needs it.
- tests/cpp/test_gorav_wrapper.cpp: new Linux g++ test, no gorav types
  (the header is self-contained). CMakeLists.txt registers it as two ctest
  cases from one binary: test_gorav_wrapper_create, test_gorav_wrapper_process.

## Done-criteria logs (logs/)

1. ctest: 9/9 pass (ctest.log, EXECUTED). The packet says "5 existing +
   2 new"; rev4 actually carries 7 ctest cases (test_noalloc from 1ns-54
   and test_ref_alignment from 1ns-56 came after the desk's count), so the
   real number is 7 existing + 2 new = 9. All pass.
2. Normal block same as before (wrapper_test.log, EXECUTED): 88200 samples
   through hit_detect;transient_restore_hd, wrapper output identical to
   the direct C-ABI float path.
3. Oversize block (wrapper_test.log, EXECUTED): PCM byte-identical after
   process(), failedBlocks 1 then 2, lastError -1, recovery block
   bit-correct and lastError back to 0.
4. block_frames 16 and 9000 (wrapper_test.log, EXECUTED): ok() false,
   createError kCreateBadBlockFrames; bad config gives kCreateFailed.
5. Bit-identity vs the rev4 wrapper (bit_identity.log, EXECUTED): one
   driver source using only the rev4 API (ctor/ok/process) compiled
   against both headers, same libhushu, 5 s deterministic signal:
   rev4 wrapper a6b92c3044cc05f587a38329c478097b7409d7734151deec3873245a49562039
   new wrapper a6b92c3044cc05f587a38329c478097b7409d7734151deec3873245a49562039
   (cmp: identical).

NOT_RUN: Swift/macOS build and any on-device run (Linux-only box), M1 numbers, listening.

secret scan: clean
