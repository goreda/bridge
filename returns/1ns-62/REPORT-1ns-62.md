# 1ns-62 — rate-aware pre_ms guard for transient_restore_hd

Base: hushu-v8-bridge-rev6.tgz sha256 e5e8acb4587c53467b0ab22ec8de763ea6a38dca9d655d6ab33ffb398e58b677.
Linux g++ -std=c++17 -O2. Every claim below is EXECUTED unless labelled NOT_RUN.
Swift/macOS NOT_RUN (no Mac in this lab).

## (a) Measurement (EXECUTED)

Method: the 1ns-58 split probe ported to a configurable sample rate
(`measurement/probe_pre_ms_sr.cpp`, signal generator
`measurement/signal_58_sr.hpp`; hit positions and lengths scaled sr/44100,
same LCG streams). Three classes (ghost/medium/deep), blocks 128/441/1024/8192,
pre_ms 0,5,10,15,20,30,50. The probe builds against the **rev5** tree because
rev6 refuses create at these rates; the DSP is identical (the rev6 guard only
gates create), so the numbers are what rev6's DSP would do if creation were
allowed. Sanity: at 44100 the probe reproduces the 1ns-59 margins exactly
(1010/1032/1451 at pre 10, block 441, ghost/medium/deep) — see
`measurement/s44_cells.csv`.

Default pre_ms 10, worst case over blocks, per rate:

| rate | detected | pre-roll clips (detected hits) | min margin (samples) |
|---|---|---|---|
| 44100 | 8/8 all cells | none | +1010 |
| 88200 | 7/8 ghost (see below); 8/8 medium/deep | **none** | +511 (ghost blk 128) |
| 96000 | 8/8 all cells | none | +119 (ghost blk 441) |
| 192000 | 6–8/8 | **all classes, blocks 128/441/1024: up to the whole 1920-sample pre-roll** | −2080 (ghost blk 1024) |

Findings per rate:

- **88200**: the default is clip-free for every detected hit. One ghost hit
  (hit 6, onset 441784) is **not detected at any pre_ms or block**, so its
  bump never exists — a whole bump lost, but pre-independent and detector-side
  (hit_detect, untouched by this item; the same signal hits 8/8 at 44100 and
  96000). Pre-roll clipping of detected hits starts at **pre_ms 20**
  (ghost blk 1024, 114 of 1764 samples); pre 15 is still clean.
- **96000**: the default is fully clean. First clip at **pre_ms 15** (ghost,
  95–360 samples, margins to −361).
- **192000**: the default loses pre-roll energy in most cells; worst case the
  whole 1920-sample pre-roll plus negative margins to −2080 (bump start behind
  the emission horizon → dead writes, 1ns-59 mechanics). The refine step also
  overshoots: t_on lands up to 2146 samples (blk 441) and 4227 samples
  (blk 1024) **before** the true onset, so bump energy is sprayed into pre-hit
  hiss and then clipped. Even pre_ms 5 (losses at blocks 128/1024/8192) and
  pre_ms 0 (blk 1024, margin −160) are not clean. **No pre_ms is measurably
  safe at 192000.**

What refine_back and the 2048 lookahead do (rev7 file:line):

- `hit_detect.cpp:46`: `refine_back = (int)(0.035 * sr)` — 1543 at 44100,
  3087 at 88200, 3360 at 96000, **6720 at 192000**. The refine window
  (`transient_restore_hd.cpp:178-188`) may place t_on up to refine_back
  samples before the trigger frame.
- `transient_restore_hd.cpp:25`: `lookaheadFrames() = 2048` — fixed, not
  rate-scaled: 46.4 ms at 44.1k but only **10.7 ms at 192k**. Emission horizon
  `e0 = clock_ - 2048 - t0_` (`:202`); bump start `t_on - pre_` (`:193`);
  starts behind the horizon are dead writes (`:195` k0<0 drops the write).
- So the safety margin is `2048 + (t_on - block_start) - pre`. At 88200/96000
  real refine reach past the onset stays under ~1k samples and the default
  fits; at 192000 the refine overshoot alone (−4227) exceeds the 2048-sample
  horizon, before any pre is added. No pre_ms guard can fix that — the
  lookahead would have to grow.

## (b) Guard change (EXECUTED)

Edit scope kept: `src/stages/transient_restore_hd.cpp` guard only (plus its
test). Diff: `rev6_to_rev7.diff`; whole changed files under `files/`.

The bound `2048 + hp_ - refine_back` is a worst case (full refine reach), so it
goes ≤ 0 from 62172 Hz and refused even pre_ms 0. The measurement supports a
floor at the default pre in samples **only at the rates measured clean**:

```
pre_limit = pre_bound
if (sr == 88200 || sr == 96000) pre_limit = max(pre_limit, (int64_t)(0.010 * sr))
```

Resulting accepted ranges:

| rate | rev6 | rev7 |
|---|---|---|
| 44100 | 0..633 | **0..633 (unchanged)** |
| 48000 | 0..496 | **0..496 (unchanged)** |
| 88200 | refused (bound −911) | 0..882 (pre 0–10 ms) |
| 96000 | refused (bound −1184) | 0..960 (pre 0–10 ms) |
| 192000 | refused (bound −4544) | **still refused, all pre_ms incl. 0** |

No silent clamp: over-limit pre_ms still throws std::runtime_error (create
returns null at the C boundary). At 192000 the message says there is no
clip-free pre_ms and names rate and limit:
`transient_restore_hd: pre_ms 10 refused: no clip-free pre_ms at 192000 Hz (limit -4544 samples)`.

Judgment calls (flagging per convention):

1. The floor is applied **only at the two measured-clean rates**, not as a
   general `max(bound, default)` rule: the measurement covers 88200/96000
   (clean) and 192000 (clipping), so unmeasured rates (e.g. 64000, 176400,
   and 50000 where bound 426 < default 500) keep the conservative worst-case
   bound until measured. This is the candidate formula with its "when the
   default is measured clean" condition taken literally per measured rate.
2. **192000: say so and stop.** The default clips there at every pre_ms
   including 0; the only real fix is a larger lookahead, i.e. a delay change,
   which is out of scope. The guard keeps refusing at 192000 with an
   informative message.
3. The 88200 ghost detection miss is reported, not fixed: it is pre-independent
   and lives in hit_detect, outside the edit scope.

## (c) Tests (EXECUTED)

`tests/cpp/test_tr_pre_limit.cpp` extended:

- 88200, 96000: default and pre_ms 0 accepted, pre_ms 10 accepted (== limit),
  pre_ms 11 refused.
- 192000: default and pre_ms 0 refused; refusal text checked to name the rate
  ("192000") and the limit ("-4544").
- 44100/48000 cases from 1ns-61 unchanged (0..633 / 0..496 edges).
- `ctest`: 10/10 pass (`logs/ctest62_full.log`).

Differential, rev6 vs rev7 (guard gates create only; DSP untouched), harness
`differential/diff_1ns62.cpp` (dlopen both libhushu.so, RTLD_LOCAL; chain
"hit_detect;transient_restore_hd" defaults; 1ns-60-style hiss+hits signal,
seed 1000, 7 hits, mono, 3.0 s; live at blocks 441 and 8192):

| cell | rev6 sha256 | rev7 sha256 | result |
|---|---|---|---|
| 44100 blk 441 | f548bf3272034d57d2b5e274746a70c665467112d5782ae037f956847f5b823f | f548bf3272034d57d2b5e274746a70c665467112d5782ae037f956847f5b823f | bit-identical |
| 44100 blk 8192 | f548bf32…5b823f | f548bf32…5b823f | bit-identical |
| 48000 blk 441 | 14ea2a57fecd87b11ee3dff470429bbc1f4bb057abf2084a606e040eae31d360 | 14ea2a57fecd87b11ee3dff470429bbc1f4bb057abf2084a606e040eae31d360 | bit-identical |
| 48000 blk 8192 | 14ea2a57…31d360 | 14ea2a57…31d360 | bit-identical |

(`cmp -s` on the raw float32 outputs; full hashes in
`differential/diff_1ns62_sha256.log`. Raw .f32 outputs not included — no audio
in returns.) No measured number at 44100/48000 changed.

## Packaging

- Package `hushu-v8-bridge-rev7.tgz`: whole tree, SHA256SUMS inside, verified
  from a fresh extract (sha256sum -c clean, rebuild + ctest 10/10 from the
  extract).
- No audio files, no held files, no credentials. Secret scan: clean.
- Build: Linux g++ -std=c++17 -O2. Swift/macOS NOT_RUN.
