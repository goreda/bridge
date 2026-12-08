# 1ns-70 — Header-contract audit of rev9

Status: EXECUTED (Linux g++ -std=c++17 -O2; read-only, edits nothing). Swift/macOS NOT_RUN.
Scope: include/hushu/hushu.h, README.md, wrappers/gorav/hushu_gorav.hpp vs the 13 ctest cases (test_fft, test_filters, test_wav, test_chain, test_detector, test_noalloc, test_ref_alignment, test_tr_pre_limit, test_nonfinite, test_block_carry, test_minblock, test_gorav_wrapper_create, test_gorav_wrapper_process). Base: master rev9 (which carries the 1ns-68 interface — see C6).

## Promise table

| Promise (quote, file:line) | Covering test | Result |
|---|---|---|
| "No allocation and no locks inside hushu_chain_process after the first (warm-up) block" (hushu.h:10-13) | test_noalloc | PASS (counted 0 allocs / 1000 blocks) |
| HUSHU_MIN/MAX_BLOCK_FRAMES 32/8192 "conservative cross-chain guard" (hushu.h:28-29) | test_noalloc, test_minblock | PASS (31 null; 8192 ok; 8193 null w/ TR) |
| "Unknown stage name or bad parameter -> NULL" (hushu.h:37) | NONE | probe P1/P2 OK |
| "block_frames >= 32 and <= strictest live stage's history capacity" (hushu.h:38-42) | test_noalloc | PASS (TR 8192; hit_detect 10554 @44.1k) |
| minBlockFrames note, default 0, sub-hop stream-locked (hushu.h:43-47, 1ns-68) | test_minblock | PASS |
| has_prepass = 1 iff pre-pass stage present (hushu.h:52-53) | NONE | probe P5 OK (v7 -> 1, live chain -> 0) |
| delay_frames = total live lookahead (hushu.h:56-58) | test_block_carry (4096) | PASS; probe P6 OK (TR alone 2048) |
| "frames may be any size up to block_frames" (hushu.h:63) | test_block_carry | PASS (32..8192 mixed schedules) |
| "-1 on bad arguments or frames > block_frames (block left unprocessed)" (hushu.h:64-65) | test_noalloc (-1) | PASS; untouched half: NONE -> probe P3 OK (513-float buffer memcmp-identical) |
| "-2 on internal error; no exception crosses the C boundary" (hushu.h:65-67) | NONE | structural only: catch (...) -> -2 at api.cpp process/process_offline; no fault-injection harness exists. Not probeable without one. |
| "-3 when any sample is non-finite ... block left untouched, nothing stored" (hushu.h:65-67, 75-76) | test_nonfinite | PASS (NaN/+Inf/-Inf x first/mid/last x live/offline) |
| Offline: full chain, "delay-compensated ... time-aligned" (hushu.h:71-74) | test_ref_alignment | PASS |
| "in and out may not alias" (hushu.h:74) | NONE | caller contract; NOT checked in code (no alias test in api/chain) — wording E5 below |
| Detections "bounded at 4096 ... OLDEST dropped" (hushu.h:84-85) | NONE | probe P4 OK (600 s thump train, ~6000 fires; n=4096, first kept at 190.408 s) |
| Thread rule for detections, "no lock by design" (hushu.h:85-87) | NONE | doc-only by nature (no concurrency test possible in ctest scope) |
| "The live path never runs a pre-pass stage" (README.md:26) | partial | structural (chain.cpp runs only isLive() stages); P5 confirms the flag |
| hit_detect "false-fire-free on loud flat hiss" (README.md:29) | test_detector | PASS |
| TR "46.4 ms lookahead, reported" (README.md:31) | test_block_carry/P6 (2048 frames) | PASS but rate-specific wording, see C2 |
| v7 parity 129-138 dB SNR, bench table (README.md:59-62) | NONE (python parity suite, needs numpy/scipy — not in ctest, NOT_RUN here) | unverified in this audit |
| TR CPU "3.2% @5ms, 4.6% @10ms" (README.md:63-64) | NONE | predates rev7-rev9, see C3 |
| Wrapper: process() allocation-free/lock-free, preallocated at construction (hushu_gorav.hpp:7-9) | test_gorav_wrapper_process | PASS |
| Wrapper: rejected blocks leave PCM untouched + counted (hushu_gorav.hpp:13-16, 86-87) | test_gorav_wrapper_process | PASS |
| Wrapper kCreateBadBlockFrames "block_frames outside 32..8192" (hushu_gorav.hpp:39, 71) | test_gorav_wrapper_create | PASS as coded, but see C1 |
| Wrapper integration note on -3 (hushu_gorav.hpp:79-82) | test_nonfinite + code read | accurate |

## Contradictions after rev6 -> rev9

- **C1.** Wrapper's fixed 32..8192 create guard vs the core's per-stage maxBlockFrames: since the rate-dependent formula (rev6 era), a hit_detect-only chain at 48 kHz is legal up to 10944 in the core but refused by the wrapper. Conservative and safe, but the text "outside 32..8192" presents a wrapper choice as the core rule. (8192 text vs maxBlockFrames formula.)
- **C2.** README.md:31 "46.4 ms lookahead" is 2048/44100; at 48 kHz the same 2048 frames are 42.7 ms. The number is rate-specific and not labeled.
- **C3.** README.md:63-64 CPU numbers (3.2%/4.6%) predate the rev7 pre_ms guard, the 1ns-65 non-finite scan (+~1.4% at 441 frames) and the 1ns-67 carry; stale until re-benched.
- **C4.** hushu.h now carries two overlapping create-bounds comments (the rev6-era :38-42 block and the 1ns-68 :43-47 block) saying the same thing differently; the newer block also uses an em-dash.
- **C5.** hushu.h:74 "may not alias" is enforced nowhere; a caller violating it gets undefined behavior with no -1.
- **C6.** Desk closed 1ns-68 without integrating, but this master carries it: minBlockFrames exists here (hushu.h:43-47, stage.hpp, api.cpp, test_minblock) and not in the desk's rev9. Audit base ambiguity — the desk's tree lacks rows 5 of the table.
- **C7.** README.md:26-27 "The live path never runs a pre-pass stage" — true and structural; listed only because the wrapper comment tells integrators to check prepassOnly() while the core skips silently; consistent, no action.

## Smallest text-only edit list

- E1 (wrapper, listed not done — lab does not edit the wrapper): hushu_gorav.hpp:39 and :71, "block_frames outside 32..8192" -> "block_frames outside the conservative guard 32..8192 (stricter than the core for hit_detect-only chains)".
- E2 README.md:31: "(46.4 ms lookahead, reported)" -> "(2048 frames lookahead, 46.4 ms at 44.1 kHz, reported)".
- E3 README.md:63-64: mark the CPU numbers as measured pre-rev7, pending re-bench on the current core.
- E4 hushu.h: merge :38-47 into one bounds comment (floor 32; per-stage min via minBlockFrames default 0; per-stage max via maxBlockFrames; 8192/10554 examples); drop the em-dash.
- E5 hushu.h:74: "in and out may not alias" -> "in and out may not alias (not checked; aliasing is undefined behaviour)".

## Deliverables

returns/1ns-70/: this report, probe_1ns70.cpp, probe output (probe_out.txt), EXECUTED-LOG.txt. secret scan: clean
