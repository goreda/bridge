# 1ns-68 — minBlockFrames interface (interim min-block counterpart)

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS: NOT_RUN. On top of rev9.

## What still applies after 1ns-67 (which returned first)

The card's stage minimums (hit_detect / transient_restore_hd return 128) do NOT survive 1ns-67: with the remainder carry the frame grid locks to the stream, so blocks below the 128-sample hop produce correct, schedule-invariant results (1ns-67 requirement (1): any schedule 32-8192 == uniform 8192 bit for bit, 902/902 cells; test_block_carry asserts create at 32 succeeds). Refusing 32-127 now would re-break fixed behavior, so both stages keep the interface default 0. What was delivered:

- `Stage::minBlockFrames(int sr)` in src/core/stage.hpp, default 0, documented (counterpart of maxBlockFrames).
- Enforcement in hushu_chain_create (src/core/api.cpp): create returns nullptr below the strictest live stage's minimum; the flat floor of 32 still applies.
- hushu.h comment documenting the create-time bounds.
- test_minblock.cpp (registered in CMake): 31 rejected (flat floor); 32/100/127/128/129/441/1000 accepted for hit_detect;transient_restore_hd (post-carry semantics); v7-only chain at 32 accepted (v7 is pre-pass only, no live minimum).

## Tests

ctest 13/13 PASS (test_minblock new; test_noalloc and test_block_carry re-pass on the edited tree). Differential at blocks 128+ vs rev8: the edit touches no processing path (one virtual function + a create-time check); verified by a 180-cell grid chunk (3 chains x 2 sr x 2 ch x {128,4096,8192} x 5 seeds): 0/180 audio differences, detection lists exactly equal (m68_1000_1005.csv, m68dets.csv), on top of the full 720-cell multiples grid run for rev9 in 1ns-67.

## Wrapper

Integration note, lab does not do this (wrapper NOT edited, per card): if the gorav wrapper wants its own guard, the counterparts are a constant 32 (the flat floor) and kCreateBadBlockFrames for create-failure accounting; the wrapper's existing failedBlocks_ path already counts any null create it surfaces.

## Files

src/core/stage.hpp, src/core/api.cpp, include/hushu/hushu.h (comment), tests/cpp/test_minblock.cpp, CMakeLists.txt — whole files in files/. No new package: no processing-path change (rev9 remains the current package); master repo synced.

secret scan: clean
