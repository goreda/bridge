# 1ns-66 — Does hit_detect output depend on block size?

Status: EXECUTED (Linux g++ -std=c++17 -O2, rev7 unchanged; read-only probe). Swift/macOS: NOT_RUN.
Answer: **yes, structurally.** Only block sizes that are multiples of the 128-sample hop reproduce the block-8192 reference exactly.

## (a) Measurement

rev7, chain `hit_detect` alone, blocks {32, 100, 127, 128, 129, 441, 1000, 4096, 8192}, reference = 8192. Signals: 1ns-60 generator (20 seeds x 3 s, 20 hits, 44100/48000, mono+stereo = 80 cells) + the 1ns-64 ghost signal (cls 0, 8 s mono, both rates = 2 cells). Detection = {time_s, strength_db, klass} via hushu_chain_detections; sets matched by time within 20 ms (min_gap is 25 ms). Full per-cell data: compare_cells.csv; raw detections: dets_gen60.csv, dets_ghost.csv.

| block | cells differing / 82 | missing | extra | max onset offset on matched |
|---|---|---|---|---|
| 32 | 82 | 1539 (all) | 0 | - |
| 100 | 82 | 1539 (all) | 0 | - |
| 127 | 82 | 1539 (all) | 0 | - |
| 128 | 1 | 1 | 1 | 13.3 ms |
| 129 | 1 | 0 | 1 | 14.4 ms |
| 441 | 80 | 80 | 0 | 15.9 ms |
| 1000 | 81 | 80 | 1 | 13.3 ms |
| 4096 | 0 | 0 | 0 | 0 |

Key cells:
- Blocks 32/100/127 produce ZERO detections on every cell — see (b.1).
- Block 4096 (32 x hop) is exactly identical to 8192 in all 82 cells. Block 128 is exact except one ghost cell.
- Blocks 441 and 1000 miss exactly one hit in 80/82 gen60 cells: always the FIRST hit (first difference at 0.494-0.503 s, just past the 0.5 s burn-in). See (b.3).
- Ghost signal at 48000 (hits at the zhi/zlo threshold edge, cf. 1ns-64): blk 129 fires an EXTRA detection (4.3390 s on top of the reference's 4.4114 s — a changed decision on the same hit region), blk 128 moves one onset 2.0062 -> 2.0291 s (+23 ms), and klass labels flip (e.g. 3.2071 s: klass 1 at 8192/4096/129, klass 0 at 441/1000) because strength_db moves with frame phase.

## (b) Causes (rev7 file:line)

1. **`steps = n / hp` per block** (src/stages/hit_detect.cpp:176, hp = 128 fixed for all sr). Only floor(n/128) frames run per block; the remaining n mod 128 samples never advance a frame. For n < 128 (blocks 32/100/127) steps = 0 — the frame loop never executes, so hit_detect can never fire regardless of signal. Detection is silently dead for blocks smaller than the hop.
2. **Frame phase vs hop grid.** For n not a multiple of 128, the first frame of each block restarts at si = 1, so the frame-end grid drifts by (n mod 128) samples per block and (n mod 128)/n of all hops never run (441: 13% of hops skipped; 1000: 10%; 129: 0.8%). Frames then window slightly different samples, so zhi/zlo (fire gate hit_detect.cpp:92) and strength/klass (:199-200, low_lift_db :100, classify :106) wobble — flips only happen for hits at the threshold edge (the ghost class).
3. **Burn-in is counted in frames, not time** (:42 burn_in_ = 0.5/hop_s; gate at :92). With 13% of hops skipped (blk 441), 172 frames take 0.573 s of audio instead of 0.5 s, so the first hit (~0.49-0.50 s) falls back inside burn-in and is suppressed. This is the systematic single miss in the 441/1000 columns.
4. **Onset refinement reads a block-boundary-clamped envelope.** envh_ history is shifted and discarded at block starts (:162-172, memmove/memset at :166-167, t0_ jumps to the current block start when the buffer wraps), and the refine window is clamped to t0_ (:188 a = max(t0_, t_frame_end - refine_back), refine_back = 35 ms at :46). The clamp point depends on block size, so the argmax onset for the same hit can shift — the +23 ms ghost move and the 13-16 ms matched-detection offsets. The final partial block (signal length mod block) also drops its tail frames (floor division again), which is the only difference between 128 and 8192 on gen60 (tail sizes 76 vs 1228 samples) — no gen60 cell actually differed from it, but the mechanism is there.

TrailQ windows (2 s) and min_gap (25 ms) are time-based via hop_s (:45) and scale correctly per frame; they only inherit the frame-skipping above.

## (c) Harmless vs changed, and fix (text only)

- **Harmless:** onset/strength/klass wobble on matched detections when the hop-grid phase shifts (129, and the matched rows under 441/1000). Same hits, same counts; offsets stay within ~1 hop for typical hits (up to ~16-23 ms when the refine window clamps at a block boundary).
- **Changed decisions:** (i) blocks < hop = total detection loss; (ii) first-hit suppression after burn-in under 441/1000 — real missed hits on clean content; (iii) threshold-edge extra/moved fires on ghost-class hits (129 extra at 4.339 s; 128 onset moved 23 ms).
- **Fix (not implemented, card is text-only):** carry the remainder across blocks — keep a small leftover of (accumulated mod hp) samples and advance floor((leftover + n) / hp) frames over the concatenation, so the hop grid stays phase-locked to the stream, not to block boundaries. That single change fixes (1) blocks < hop (frames run once enough samples accumulate), (2) phase drift and skipped hops, (3) burn-in time stretch, and the tail-frame loss; what remains is (4) the envh_ shift clamp, fixable by keeping refine_back + Nf samples of envelope before t0_ instead of shifting to the block start. Expected cost: one extra memcpy of < 128 samples per block, negligible.

## Deliverables

returns/1ns-66/: this report, harness_1ns66.cpp, dets_gen60.csv (8960 detection rows), dets_ghost.csv, compare_cells.csv, compare_summary.txt, EXECUTED-LOG.txt. No src change, no new package (rev7 remains current core; rev8 from 1ns-65 is the latest package).

secret scan: clean
