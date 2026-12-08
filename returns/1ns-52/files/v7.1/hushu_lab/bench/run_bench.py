"""Hushu test bench (bridge variant). Runs methods x inputs, writes results.csv + results.md.

This variant ships NO audio. The semi-synthetic set always runs; its noise bed
is fully synthetic by default, or matched to the stationary noise floor of a
clip you supply with --bed-clip. Real-recording rows run only for clips you
pass yourself (--clip-alizadeh / --clip-pirniyakan, your own local files).
Nothing is downloaded; no network.

Usage:
  python3 -m hushu_lab.bench.run_bench [--clip-alizadeh X.wav] [--clip-pirniyakan Y.wav] \
      [--bed-clip B.wav] [--v7 vendor/hushu-v7] [--out DIR]
Needs: numpy, scipy. The platform label is printed on all outputs.
"""
import argparse, csv, os, sys, platform
import numpy as np
import scipy.io.wavfile as wf
import scipy.signal as sg

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from hushu_lab.stages import V7Core, TransientRestore, TransientRestoreCausal, StageContext
from hushu_lab.bench import synth as bsynth, metrics as bm
from hushu_lab.bench.runner import run_batch, run_blocks

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PLATFORM = "machine: %s (%s), Python NumPy/SciPy - local run, not a cloud-VM number" % (
    platform.machine() or "unknown", platform.platform())

def load44(path):
    s, x = wf.read(path); x = x.astype(np.float32)
    if x.ndim > 1: x = x.mean(1)
    x = x / 32768
    if s != 44100: x = sg.resample_poly(x, 44100, s)
    return x.astype(np.float32)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--clip-alizadeh', default=None,
                    help='your own Alizadeh-concert clip (wav); runs with the SBR patch settings of the chat baseline')
    ap.add_argument('--clip-pirniyakan', default=None,
                    help='your own Pirniyakan clip (wav)')
    ap.add_argument('--bed-clip', default=None,
                    help='any noisy recording whose stationary noise floor the synthetic bed should match; default: fully synthetic bed')
    ap.add_argument('--out', default='.')
    ap.add_argument('--v7', default=os.path.join(ROOT, 'vendor', 'hushu-v7'))
    args = ap.parse_args()
    sr = 44100
    rows = []

    # inputs
    bed_path = args.bed_clip or args.clip_pirniyakan
    if bed_path:
        bed_src = load44(bed_path)
        bed_desc = ("stationary bed matched to the 2nd-percentile noise spectrum of the user-supplied clip "
                    + os.path.basename(bed_path))
    else:
        bed_src = None
        bed_desc = "fully synthetic stationary white bed (-55 dBFS RMS); no reference clip supplied"
    truth, noisy, onsets = bsynth.make_set(bed_src, sr)
    inputs = [('synthetic-hits+bed', noisy, truth, onsets, None)]
    if args.clip_alizadeh:
        inputs.append(('user-clip-alizadeh', load44(args.clip_alizadeh), None, None, (6201.6, 9500.0)))
    if args.clip_pirniyakan:
        inputs.append(('user-clip-pirniyakan', load44(args.clip_pirniyakan), None, None, None))

    for iname, x, tru, ons, sbr in inputs:
        v7 = V7Core(sbr_offset_hz=sbr[0] if sbr else None, sbr_start_hz=sbr[1] if sbr else None, hushu_path=args.v7)
        ctx7, t_v7, _ = run_batch(v7, x, sr, {'reference': x})
        y7 = ctx7.audio
        # reference onsets for real clips: batch detector on v7's own stage
        if ons is None:
            tr_det = TransientRestore()
            od, osc = tr_det.detect(x, sr)
            ons_all = od
            ons_by_class = {'all': list(od)}
        else:
            ons_all = [t for ts in ons.values() for t in ts]
            ons_by_class = ons
        methods = [('v7_core', y7, t_v7, None, False, 0.0)]
        # batch TR
        trb = TransientRestore()
        ctxB, t_b, _ = run_batch(trb, y7.copy(), sr, {'reference': x})
        methods.append(('v7+TransientRestore(batch)', ctxB.audio, t_v7 + t_b, t_b, False, 0.0))
        # causal TR at 10 ms blocks
        trc = TransientRestoreCausal()
        yC, times, delay = run_blocks(trc, y7.copy(), sr, 441, {'reference': x})
        t_c = float(times.sum())
        methods.append(('v7+TransientRestoreCausal(10ms blocks)', yC, t_v7 + t_c, t_c, True, delay / sr * 1000))

        for mname, y, t_all, t_stage, causal, la_ms in methods:
            # no level normalisation: attack preservation is judged at absolute level
            pass
            dur = len(x) / sr
            row = {'method': mname, 'input': iname, 'causal': causal, 'lookahead_ms': round(la_ms, 1),
                   'total_s': round(t_all, 3), 'ms_per_10ms_block': round(t_all / dur * 0.01 * 1000, 4),
                   'pct_one_core': round(100 * t_all / dur, 2)}
            if tru is not None:
                row['SDR_vs_truth'] = round(bm.sisdr(tru[:len(y)], y), 2)
            # attack preservation is always measured against the (noisy) ORIGINAL,
            # per the owner's condition: peak and shape within 0.5 dB of the original
            am = bm.attack_metrics(x, y, sr, ons_by_class)
            for k, (pk, e20) in am.items():
                row['peak_err_%s_dB' % k] = round(pk, 2)
                row['e20_err_%s_dB' % k] = round(e20, 2)
            row['gap_hiss_vs_v7_dB'] = round(bm.gap_hiss_db(y7, y, sr, ons_all), 3)
            rows.append(row)
            print(row, flush=True)

    # causal stage per-block timing detail, both block sizes
    for blk, tag in ((220, '5ms'), (441, '10ms')):
        trc = TransientRestoreCausal()
        _, times, delay = run_blocks(trc, y7.copy(), sr, blk, {'reference': x})
        rows.append({'method': 'TransientRestoreCausal stage only (%s blocks)' % tag, 'input': 'timing-only',
                     'causal': True, 'lookahead_ms': round(delay/sr*1000, 1),
                     'total_s': round(float(times.sum()), 3),
                     'ms_per_10ms_block': round(float(np.median(times)) / blk * 441 * 1000, 4) if blk == 441 else round(float(np.median(times)) * 441 / blk * 1000, 4),
                     'pct_one_core': round(100 * float(np.median(times)) / (blk / sr), 2),
                     'block_p95_ms': round(float(np.percentile(times, 95)) * 1000, 4)})

    keys = sorted({k for r in rows for k in r})
    with open(os.path.join(args.out, 'results.csv'), 'w', newline='') as f:
        w = csv.DictWriter(f, keys); w.writeheader()
        for r in rows: w.writerow(r)
    with open(os.path.join(args.out, 'results.md'), 'w') as f:
        f.write('# Hushu bench results (bridge variant)\n\nPlatform: %s\n\nBed: %s\n\n' % (PLATFORM, bed_desc))
        f.write('| ' + ' | '.join(keys) + ' |\n')
        f.write('|' + '---|' * len(keys) + '\n')
        for r in rows:
            f.write('| ' + ' | '.join(str(r.get(k, '')) for k in keys) + ' |\n')
    print('wrote results.csv / results.md')

if __name__ == '__main__':
    main()
