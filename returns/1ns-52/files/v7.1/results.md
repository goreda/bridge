# Hushu bench baseline

Platform: Linux cloud VM, Xeon 2.60 GHz (2 shared cores), NumPy+OpenBLAS, Python (NOT an M2)

Note (2026-12-08, 1ns-52): the two timing-only rows previously carried seconds in ms_per_10ms_block; values are now in ms (derived from pct_one_core: ms per 10 ms block = pct_one_core x 0.1). Harness fixed in hushu_lab/bench/run_bench.py.

| SDR_vs_truth | block_p95_ms | causal | e20_err_all_dB | e20_err_ghost_dB | e20_err_loud_dB | e20_err_medium_dB | e20_err_roll_dB | gap_hiss_vs_v7_dB | input | lookahead_ms | method | ms_per_10ms_block | pct_one_core | peak_err_all_dB | peak_err_ghost_dB | peak_err_loud_dB | peak_err_medium_dB | peak_err_roll_dB | total_s |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| -6.92 |  | False |  | -10.68 | -0.84 | -2.39 | -0.68 | 0.0 | synthetic-hits+real-hiss | 0.0 | v7_core | 1.1984 | 11.98 |  | -9.94 | -1.11 | -1.96 | -1.06 | 2.876 |
| -6.9 |  | False |  | -1.27 | -0.21 | -0.4 | -0.65 | 0.0 | synthetic-hits+real-hiss | 0.0 | v7+TransientRestore(batch) | 1.3249 | 13.25 |  | -0.34 | -0.12 | -0.08 | -0.76 | 3.18 |
| -6.99 |  | True |  | -2.77 | -0.64 | -1.61 | -0.64 | 0.0 | synthetic-hits+real-hiss | 46.4 | v7+TransientRestoreCausal(10ms blocks) | 1.3689 | 13.69 |  | -0.76 | -0.85 | -1.67 | -1.06 | 3.285 |
|  |  | False | -2.66 |  |  |  |  | 0.0 | alizadeh-real | 0.0 | v7_core | 0.9498 | 9.5 | -3.92 |  |  |  |  | 3.799 |
|  |  | False | -0.46 |  |  |  |  | 0.0 | alizadeh-real | 0.0 | v7+TransientRestore(batch) | 1.0464 | 10.46 | -0.23 |  |  |  |  | 4.186 |
|  |  | True | -1.67 |  |  |  |  | 0.31 | alizadeh-real | 46.4 | v7+TransientRestoreCausal(10ms blocks) | 1.1158 | 11.16 | -2.24 |  |  |  |  | 4.463 |
|  |  | False | -2.15 |  |  |  |  | 0.0 | pirniyakan-real | 0.0 | v7_core | 1.2381 | 12.38 | -3.85 |  |  |  |  | 4.952 |
|  |  | False | -1.09 |  |  |  |  | 0.0 | pirniyakan-real | 0.0 | v7+TransientRestore(batch) | 1.3346 | 13.35 | -1.85 |  |  |  |  | 5.338 |
|  |  | True | -1.84 |  |  |  |  | 12.093 | pirniyakan-real | 46.4 | v7+TransientRestoreCausal(10ms blocks) | 1.403 | 14.03 | -2.5 |  |  |  |  | 5.612 |
|  | 0.1074 | True |  |  |  |  |  |  | timing-only | 46.4 | TransientRestoreCausal stage only (5ms blocks) | 0.133 | 1.33 |  |  |  |  |  | 0.607 |
|  | 0.2196 | True |  |  |  |  |  |  | timing-only | 46.4 | TransientRestoreCausal stage only (10ms blocks) | 0.155 | 1.55 |  |  |  |  |  | 0.669 |
