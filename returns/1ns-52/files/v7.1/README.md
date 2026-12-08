# Hushu v7.1 (Python reference and oracle)

This package supersedes the name "v7.1": an earlier, rejected experiment used
that label (owner note, 2026-12-08). That experiment's content is NOT included
here; this package is the current v7.1.

## What this is
The Python state of the Hushu restoration line: the frozen v7 core plus the
merged modular bench harness and every v8-candidate stage measured so far.
This Python package is the REFERENCE and ORACLE only. v8 is a milestone: the
modular real-core architecture (one C++ core with a C ABI, Accelerate/vDSP,
mpv audio-filter wrapper and gorav PCM-path wrapper developed in parallel,
live-first) - development continues there, clean-room, and this Python code is
what its output is measured against.

## What is DEFAULT (final)
- Hushu v7, frozen, untouched, in `vendor/hushu-v7` (core `hushu_v7.py`
  byte-identical to the frozen v7). Final settings: NMF (N=4096, hop 1024,
  K=48, noise estimate x1.5, 2nd-percentile floor), floor -35 dB, 3-frame
  smoothing of the noise-floor power estimate (5 bins x 3 frames; the gain
  itself is not smoothed over frames), copy-consistent masking above the
  SBR patch when one is detected (`--sbr auto`), output level matched to the input.
- Run it: `python3 vendor/hushu-v7/hushu_v7.py input.wav output.wav`
- v7 is the only configuration with final settings. Everything below is
  experimental.

## What is EXPERIMENTAL (`hushu_lab/`)
Modular skeleton (stage contract in `hushu_lab/stages/base.py`), the bench
harness (`hushu_lab/bench/`), and candidate stages. Status as of 2026-12-08,
all measured on the bench (Linux-only timings), decisions by ear pending:
- `transient_restore` (batch): add-back of what v7 removes around detected
  hits, 2-8 kHz. Passes synthetic (loud/medium/ghost within the 0.5 dB
  rule; the roll class at -0.76 dB is outside it) and alizadeh; pirniyakan
  attack still -1.85 dB.
- `hit_detect` + `transient_restore_hd`: causal detector + restore (46 ms
  lookahead). Fixes the old causal variant's false-fires on loud flat hiss
  (pirniyakan gap 0.0 vs +12.09 dB). Stroke-class estimator broken (unused).
  Python cost 15.0-18.7% of a core for the chain incl. v7 (v7 alone
  7.6-12.0%); a C port target, not a ship candidate.
- `nmf_perc`: v7-line NMF with per-hit gated band lift. With transient_restore
  on top (nmf_perc+TR) it gives the best v7-line attack (pirniyakan -0.47 dB;
  nmf_perc alone is -2.60 dB) but KNOWN DEFECT (measured 2026-12-08): its
  gates leak original-level hiss into gaps (gap +0.7 dB on pirniyakan; pops
  up to +38 dB local - figure from an earlier research run, not preserved in
  any file in this package, so unmeasured as far as this package is
  concerned). Under rework; do not ship.
- `streaming_nmf`: causal live-path NMF, fast enough on Linux, fails ghost
  hits (-6.8 dB synthetic). Research direction, not a candidate yet.
- `transient_restore_causal`: superseded by transient_restore_hd.
- REJECTED BY EAR: `bt_block` (owner, 2026-12-08): audible distortions on
  pirniyakan although it passed every bench metric. Kept for reference only,
  not default anywhere. Its failure is why `hushu_lab/bench/diff_probes.py`
  exists (see below).
- Negative bench results, kept for reference: `mr_merge`, `tr_recon`,
  `tt_split`, `layer_router` (hpss/stn routers).

## Known metric gap (2026-12-08)
Attack/gap/SDR metrics passed a method the ear rejected. The bench now ships
`hushu_lab/bench/diff_probes.py`, four difference-signal probes:
A. hiss pops (2-8 kHz gap excess vs a reference output)
B. uncorrelated residual of (after - before) in music frames (gain-like
   processing scores low, re-synthesis distortion high)
C. sustained-partial envelope error and warble
D. 8-16 kHz top-band change in music spans
On pirniyakan these rank v7+TR cleanest, HD close, and flag both bt_block and
nmf_perc, matching the owner's ear. No candidate ships on attack/gap/SDR
alone anymore; a candidate must also pass the probes and a listening check.

## The bench
`./run_mac.sh` (semi-synthetic set, no audio needed; writes a
synthetic-bed-only results table) or
`./run_mac.sh /path/to/clip1.wav /path/to/clip2.wav` to add real-recording rows
from your own files. NOTE: the shipped `results.md`/`results.csv` were
produced WITH the owner's two clips (real-hiss bed); a no-argument run does
NOT reproduce them - it writes the synthetic set on a fully synthetic bed only. `run_bench_combined.py` runs every candidate in one
session. Results so far: `results.md` (v7/TR baseline), `results_combined.md`
(all pool candidates + negatives + module-order recommendation).
Pass/fail machine for the live path: a base-model Apple silicon laptop
(M1 Air profile). All timings in this package are Linux-only.

## Scope
No audio files in this package. No licensed third-party captures anywhere in
the line's public artifacts. v1-v7 stay frozen; v7.1 changes nothing about v7.
