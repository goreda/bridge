# 1ns-67 — Remainder carry: stream-locked frame grid in hit_detect + transient_restore_hd

Status: EXECUTED (Linux g++ -std=c++17 -O2). Swift/macOS: NOT_RUN. Input: rev8, output: rev9.

## Change

Both stages' frame loops ran `steps = n / hp` per block, so the frame grid locked to block boundaries. Now frames end at absolute stream positions g == 0 (mod hp): `off = hp - clock_ % hp; steps = n >= off ? 1 + (n - off) / hp : 0`, frames at `fe = off + si*hp` (hit_detect.cpp:176-183, transient_restore_hd.cpp:167-174). The carried remainder needs no new state: clock_ % hp is the carry and frame_buf_ already holds the samples. No allocation, no delay change, no FP-op reorder. When blocks are multiples of hp, clock_ % hp == 0 and off == hp: the rev8 frame sequence is reproduced exactly.

Diff: 4 files (hit_detect.cpp, transient_restore_hd.cpp, test_block_carry.cpp, CMakeLists.txt), rev8-to-rev9.diff; whole files in files/.

## Requirements

1. **Any block schedule == uniform 8192, bit for bit**: PASS. harness67 sched mode: uniform {32,100,127,128,129,441,1000,4096} + 3 mixed LCG schedules (random 32..8192 per block) vs uniform 8192; chain hit_detect;transient_restore_hd; 1ns-60 generator (20 seeds, 3 s, nhits=20) x 44100/48000 x mono/stereo = 880 cells, plus the 1ns-64 ghost signal (cls 0, both rates, 22 cells): **902/902 cells bit-identical audio AND exactly equal TR detection lists** (time, strength, klass). ctest test_block_carry: same checks + a chain created AT block 32.
2. **Multiples of 128 bit-identical to rev8 on the grid**: PASS. Grid cells with block in {128,4096,8192} (3 chains x 2 sr x 2 ch x 3 blocks x 20 seeds = **720/720 cells: audio byte-identical and detection lists exactly equal** rev8 vs rev9; m_*.csv, mdets_*.csv).
3. **First hit after burn-in found at 441/1000**: PASS (test_block_carry asserts the first TR detection time equals the 8192 reference exactly; sched grid: ndet at 441/1000 = reference in all cells).
4. **No allocation after create**: PASS — test_noalloc (1ns-54 counting test) passes; ctest 12/12 from a fresh package extract. The carry adds no state and no allocation.
5. **Delay unchanged**: PASS — hushu_chain_delay_frames = 4096 for hit_detect;transient_restore_hd (asserted in test); lookahead untouched.

## (c) Which outputs differ from rev8 — non-multiples of 128 only, with sha256 pairs

**Audio: nothing differs, in any cell** — see the note below. **Detection lists: differ only at non-multiples of 128.** Per-cell sha256 pairs of the hit_detect detection lists (1ns-66 signal set: gen60 20 seeds x 2 sr x 2 ch + ghost, blocks {32,100,127,128,129,441,1000,4096,8192}; rev8 side from the 1ns-66 runs — the 1ns-65 guard does not change detections on finite signals; rev9 side from the same harness on rev9):

| block | cells differing / 82 |
|---|---|
| 32, 100, 127 | 82/82 (rev8: zero detections; rev9: full set) |
| 129, 441, 1000 | 82/82 (rev8: drifted grid, misses, strength/klass wobble; rev9: equals the 8192 reference) |
| 128, 4096, 8192 | 0/82 (multiples: identical) |

Pairs: differs_from_rev8.csv (656 rows, one per cell per non-reference block + references).

## Important context discovered during verification

**TR's audio path is inert in every chain the core can currently build.** The chain hands each stage a reference delayed to match that stage's own input (chain.cpp:40-47); hit_detect's audio path is a pure 2048-sample delay, so TR's reference equals its input sample-for-sample and the band-limited difference dh = filt(ref) - filt(out) is identically zero. Bumps are written to wh_ but multiplied by dh == 0 at emit. Verified directly: TR chain output == hit_detect output + 2048-sample delay, max abs diff 0.0 over 3 s with five strong thumps, on both rev8 and rev9. Consequences: (1)'s audio bit-identity held even in rev8 (1ns-66's differences were detection-only); the packet's audible effect is nil with today's stage set — TR's restore only becomes audible behind a stage that actually modifies audio. Not in scope to change; flagged for the owner.

**Residual (unchanged, out of scope)**: hit_detect's own envh_ block-shift clamp (1ns-66 (c) item 4) can still wobble a refined onset by up to ~23 ms in rare cases; rev9 hit_detect detections at non-multiple blocks match the 8192 reference on count/strength/klass and onsets within that envelope (sched run: HD onsets within 30 ms, TR onsets exact). Fixing the clamp changes multiples-of-128 detection output vs rev8, which requirement (2) forbids.

## Deliverables

hushu-v8-bridge-rev9.tgz (SHA256SUMS inside; fresh-extract verify: checksums OK, rebuild, ctest 12/12); returns/1ns-67/: this report, rev8-to-rev9.diff, files/ (4 whole changed files), sched_*.csv (902 rev9 cells + 88 rev8 baseline cells), m_*.csv + mdets_*.csv (720-cell multiples grid), r9_gen60.csv/r9_ghost.csv (rev9 detections), differs_from_rev8.csv (656 sha256 pairs), harness_1ns67.cpp, EXECUTED-LOG.txt.

secret scan: clean
