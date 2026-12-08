# 1ns-69 — How often does onset refine depend on the block schedule?

Status: EXECUTED (Linux g++ -std=c++17 -O2, rev9 + scratch shadow; no src change in any package). Swift/macOS: NOT_RUN.

## (a) rev9: 1000 random schedules vs uniform 8192

Setup: chain hit_detect alone, 1ns-60 generator (3 s, 20 hits, signal seed 1000), mono, 44100 and 48000 Hz; 1000 random block schedules per rate (per-block length uniform in 32..8192; schedule seeds ss = 1..1000, LCG state ss*2654435761+97 — fixed and listed). Reference: uniform 8192. Data: sum_*.csv (2000 schedule rows), det_*.csv (every differing detection).

- **1723/2000 schedules (86.2%)** produce a detection list different from uniform 8192.
- **3489 differing detections; ALL are onset (time_s) shifts. Strength_db and klass NEVER differ** (0 cases — the carry of 1ns-67 locks the firing frames; only the refine argmax moves).
- Onset shift |dt|: **max 12.09 ms, p50 4.58 ms, p95 10.34 ms**. (The desk's 5.9 ms case sits at p~60.)
- What shifting hits have in common: **3489/3489 shifted onsets lie within refine_back (35 ms) after an envh_ shift boundary** on one side or the other (2813 schedule-side, 1386 reference-side, 710 both; 0 outside). Mechanism: hit_detect's envelope history shift discards everything before the current block start (hit_detect.cpp:163-169, t0_ jumps to clock_), and the refine window clamps at t0_ (:188 a = max(t0_, t_frame_end - refine_back)); the argmax then runs over a truncated envelope. Shifts fire every ~8500 samples (envh_ size 10554 floats @44.1k; need+2048 > size), so ~15-20% of the timeline is clamp-exposed in random schedules; hits landing there shift.

## (b) Shadow fix (scratch tree /tmp/rt69/shadow, NOT in the package)

Change (hit_detect.cpp init + shift, hit_detect.hpp member): keep refine_back + 2048 samples of envelope across shifts (env_keep_ = 2048 + det_->refine_back; shift = clock_ - env_keep_ - t0_) and size envh_ as env_keep_ + maxBlockFrames + 2048. The refine window can then never clamp: window start >= clock_ + hp - refine_back > clock_ - env_keep_ = t0_.

Memory cost per hit_detect instance (envh_, floats*4B):

| rate | rev9 | shadow | delta |
|---|---|---|---|
| 44100 | 42,216 B | 64,772 B | +22,556 B (+53%) |
| 48000 | 43,776 B | 66,880 B | +23,104 B (+53%) |
| 96000 | 62,976 B | 92,800 B | +29,824 B (+47%) |

Rerun, same 2000 schedules: **0/2000 schedules differ, 0 differing detections.** Shadow ctest: 13/13 PASS.

Cost vs rev9 at multiples of 128 (the bit-identity surface 1ns-67 (2) froze): on the 1ns-66 signal set (gen60 20 seeds x 2 sr x mono+stereo + ghost, blocks {128,4096,8192}, 246 cells): **166/246 cells differ, 223 detections change — all onset corrections, max 23.0 ms**, moving clamped values to the unclamped ones (e.g. ghost@48k blk128 onset 2.0291 -> 2.0062 s, back onto the true onset). No count/strength/klass changes observed in this set.

## (c) Recommendation (text only)

Ship it, as a diagnostics correction in the next core rev, with the CHANGELOG line saying detection onsets at ALL block sizes become schedule-invariant and that onsets previously reported near history-shift boundaries were late by up to ~23 ms. Reasoning: the wobble is pure diagnostics (audio is untouched — TR is inert in current chains per 1ns-67), the current values are wrong (argmax over a truncated envelope), the fix is 3 lines and +23 KB per instance, and 0/2000 vs 86% is the whole story. The cost — changing 223 previously frozen detection values at multiples of 128 — is a one-time correction, and 1ns-67's (2) constraint was about not regressing rev8 accidentally, not about freezing a bug. If the desk wants a compatibility path, gate nothing: there is no config surface for detections; just ship and note it.

## Deliverables

returns/1ns-69/: this report, harness_1ns69.cpp, sum_*.csv + det_*.csv (rev9, 2000 schedules), ssum_*.csv + sdet_*.csv (shadow, 2000 schedules), sh_gen60.csv + sh_ghost.csv (shadow multiples runs), shadow diff, EXECUTED-LOG.txt.

secret scan: clean
