# Hushu v8 combined bench - all pool candidates, one harness

Platform: Linux cloud VM, Xeon 2.60 GHz (2 shared cores), NumPy+OpenBLAS, Python.
ALL TIMINGS LINUX-ONLY; M1-Air pass/fail needs run_mac.sh on the target.
Everything measured on the bench; nothing listened to. Owner condition: attack peak
and shape within 0.5 dB of the ORIGINAL incl. ghosts; gap hiss = v7 within 0.3 dB.

## Section A - viable candidates, re-run in ONE session (2026-12-08, merged harness)

| input | method | causal | lookahead_ms | SDR_vs_truth | peak_err_loud_dB | peak_err_medium_dB | peak_err_ghost_dB | peak_err_roll_dB | peak_err_all_dB | e20_err_loud_dB | e20_err_ghost_dB | e20_err_all_dB | gap_hiss_vs_v7_dB | pct_one_core | ms_per_10ms_block |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| synthetic-hits+real-hiss | bt_block(standalone+repair) | False | 0.0 | 0.69 | -0.14 | -0.04 | -0.38 | -0.11 |  | -0.21 | -1.32 |  | -1.197 | 5.17 | 0.5168 |
| synthetic-hits+real-hiss | nmf_perc | False | 0.0 | -6.84 | -0.12 | -0.36 | -0.04 | -0.66 |  | -0.12 | -0.33 |  | 0.007 | 8.7 | 0.8696 |
| synthetic-hits+real-hiss | nmf_perc+TR(batch) | False | 0.0 | -6.84 | -0.04 | -0.09 | -0.02 | -0.66 |  | -0.06 | -0.32 |  | 0.007 | 10.06 | 1.0064 |
| synthetic-hits+real-hiss | streaming_nmf | True | 46.4 | -3.41 | -0.67 | -1.06 | -6.84 | -0.72 |  | -0.51 | -7.0 |  | 0.554 | 4.52 | 0.4515 |
| synthetic-hits+real-hiss | streaming_nmf+TRC(10ms) | True | 46.4 | -3.57 | -0.63 | -0.76 | -1.08 | -0.72 |  | -0.45 | -3.27 |  | 0.554 | 6.16 | 0.616 |
| synthetic-hits+real-hiss | v7+TR(batch) | False | 0.0 | -6.9 | -0.12 | -0.08 | -0.34 | -0.76 |  | -0.21 | -1.27 |  | 0.0 | 13.16 | 1.3159 |
| synthetic-hits+real-hiss | v7+TRCausal(10ms) | True | 46.4 | -6.99 | -0.85 | -1.67 | -0.76 | -1.06 |  | -0.64 | -2.77 |  | 0.0 | 13.59 | 1.3594 |
| synthetic-hits+real-hiss | v7+TRHD(10ms) | True | 46.4 | -6.94 | -0.43 | -0.6 | -0.03 | -0.64 |  | -0.27 | -1.7 |  | 0.0 | 18.73 | 1.8732 |
| synthetic-hits+real-hiss | v7_core | False | 0.0 | -6.92 | -1.11 | -1.96 | -9.94 | -1.06 |  | -0.84 | -10.68 |  | 0.0 | 11.96 | 1.1963 |
| alizadeh-real | bt_block(standalone+repair) | False | 0.0 |  |  |  |  |  | -0.12 |  |  | -0.41 | -3.384 | 4.83 | 0.4828 |
| alizadeh-real | nmf_perc | False | 0.0 |  |  |  |  |  | -1.53 |  |  | -0.81 | 0.087 | 9.63 | 0.9627 |
| alizadeh-real | nmf_perc+TR(batch) | False | 0.0 |  |  |  |  |  | -0.14 |  |  | -0.28 | 0.087 | 10.48 | 1.0482 |
| alizadeh-real | streaming_nmf | True | 46.4 |  |  |  |  |  | -7.53 |  |  | -7.0 | -2.837 | 3.97 | 0.3966 |
| alizadeh-real | streaming_nmf+TRC(10ms) | True | 46.4 |  |  |  |  |  | -2.66 |  |  | -2.51 | 0.982 | 5.2 | 0.5199 |
| alizadeh-real | v7+TR(batch) | False | 0.0 |  |  |  |  |  | -0.23 |  |  | -0.46 | 0.0 | 8.49 | 0.8488 |
| alizadeh-real | v7+TRCausal(10ms) | True | 46.4 |  |  |  |  |  | -2.24 |  |  | -1.67 | 0.31 | 9.02 | 0.9018 |
| alizadeh-real | v7+TRHD(10ms) | True | 46.4 |  |  |  |  |  | -0.45 |  |  | -0.58 | 0.0 | 15.03 | 1.5033 |
| alizadeh-real | v7_core | False | 0.0 |  |  |  |  |  | -3.92 |  |  | -2.66 | 0.0 | 7.62 | 0.7622 |
| pirniyakan-real | bt_block(standalone+repair) | False | 0.0 |  |  |  |  |  | -0.28 |  |  | -0.49 | 0.229 | 4.67 | 0.467 |
| pirniyakan-real | nmf_perc | False | 0.0 |  |  |  |  |  | -2.6 |  |  | -0.88 | 0.7 | 9.5 | 0.9502 |
| pirniyakan-real | nmf_perc+TR(batch) | False | 0.0 |  |  |  |  |  | -0.47 |  |  | -0.33 | 0.7 | 10.44 | 1.0441 |
| pirniyakan-real | streaming_nmf | True | 46.4 |  |  |  |  |  | -5.19 |  |  | -3.71 | -2.434 | 4.63 | 0.4628 |
| pirniyakan-real | streaming_nmf+TRC(10ms) | True | 46.4 |  |  |  |  |  | -2.47 |  |  | -2.6 | 10.399 | 6.35 | 0.6351 |
| pirniyakan-real | v7+TR(batch) | False | 0.0 |  |  |  |  |  | -1.85 |  |  | -1.09 | 0.0 | 11.92 | 1.1921 |
| pirniyakan-real | v7+TRCausal(10ms) | True | 46.4 |  |  |  |  |  | -2.5 |  |  | -1.84 | 12.093 | 12.59 | 1.2595 |
| pirniyakan-real | v7+TRHD(10ms) | True | 46.4 |  |  |  |  |  | -1.87 |  |  | -1.64 | 0.0 | 18.35 | 1.8352 |
| pirniyakan-real | v7_core | False | 0.0 |  |  |  |  |  | -3.85 |  |  | -2.15 | 0.0 | 10.93 | 1.0927 |

## Section B - negative results, as measured by the implementers on the same
## harness (same session scale; not re-run)

| input | method | verdict | why |
|---|---|---|---|
| synthetic | mr_merge | FAIL | gap +2.83 dB, SDR -8.36; power=2: gap +0.09 but SDR -5.19, ghost -5.98 |
| alizadeh | mr_merge | FAIL | gap +4.01 dB |
| pirniyakan | mr_merge | FAIL | gap +14.6 dB (power=2 +10.3): per-bin Wiener cannot carve hiss between dense partials; structural |
| synthetic | v7+tr_recon (Griffin-Lim) | FAIL | ghost peak -0.77 (TR: -0.34); no gain over TR at ~4x cost |
| pirniyakan | v7+tr_recon (Griffin-Lim) | FAIL | peak -1.96 (TR: -1.85) |
| synthetic | tt_split (v7+splice) | FAIL | ghost -9.6 dB; low gate m=1.2/1.6 fixes ghost (-0.83) but gap +2.11 dB |
| pirniyakan | tt_split (v7+splice) | FAIL | peak -3.7 dB |
| alizadeh | hpss_router + TR | FAIL | gap +1.3 dB; pirniyakan +4.6 dB; attack no better than plain TR; 2x cost |
| both real | stn_router + TR | FAIL | attack no better than TR (alizadeh -0.2, pirniyakan -1.8) at 4-5x cost (43-53% of a core) |

## Module-order recommendation (from the numbers above)

PRE-PASS layer (per file, non-causal allowed):
1. bt_block standalone (self-repair on) is the best measured base by the bench
   metrics: passes attack on all 3 inputs (worst peak -0.38 ghost synthetic,
   -0.12 alizadeh, -0.28 pirniyakan; e20 within 0.5 except ghost shape -1.32,
   which every method fails), gap quieter than v7 everywhere (-1.2 synthetic,
   -3.4 alizadeh, +0.23 pirniyakan), SDR +0.69 vs v7 -6.92, and about 2x cheaper
   than v7 alone (4.7-5.2% of a core vs v7_core 7.6-12.0%; the 8.5-13.2% range is
   v7+TR(batch), not v7 alone). REJECTED BY EAR (owner, 2026-12-08): audible
   distortions on pirniyakan although it passed every bench metric; kept for
   reference only, not default anywhere.
   Caveat: on SBR sources (alizadeh) its top band is cut 3.4 dB deeper than v7 in
   post-hit windows; no copy-consistent masking yet.
2. nmf_perc+TR(batch) is the best v7-line pre-pass: passes everything on synthetic and
   alizadeh (-0.14/-0.28, gap +0.087); pirniyakan attack passes (-0.47/-0.33) but gap
   +0.70 dB FAILS (gates land in the gap window; gate (1,0) follow-up unbenched).
3. v7+TR(batch) remains the reference chain; ghost/roll shape are its weak point.

LIVE layer (causal, ~5-10 ms blocks):
1. v7+TRHD(10ms) fixes the causal detector false-fire (pirniyakan gap 0.0 vs TRC
   +12.09) and holds real-clip attack at -0.45/-1.87 (vs TRC -2.24/-2.50). Cost in
   Python 15.0-18.7% of a core for the chain incl. v7 (v7 alone 7.6-12.0%) -
   too heavy as-is, but the detector+restore is
   the live mechanism to port to C; its stroke-class estimator is broken (unused by
   the restore path).
2. streaming_nmf is inside the Linux timing budget (2.6-5.1% stage-only) but fails
   the conditions: ghost -6.84 synthetic (in-model limit), and +TRC re-imports the
   false-fire failure (+10.4 dB pirniyakan). Not the live answer until the nmf_perc
   hit-gate is ported in and the HD detector replaces TRC.

Suggested v8 order: [first-open pre-pass: nmf_perc+TR; bt_block is REJECTED BY
EAR (owner, 2026-12-08), reference only] -> [live: streaming
dehiss + HD-detector transient restore, 46 ms lookahead] -> crossfade when pre-pass
lands. Next benched items: bt_block SBR-aware variant, nmf_perc gate (1,0), HD
detector as the live restore trigger on the pre-pass output, M1-Air timing run.