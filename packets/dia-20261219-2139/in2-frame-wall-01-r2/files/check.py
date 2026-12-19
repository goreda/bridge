import sys, argparse
def premise(p):
    d = {}
    for ln in open(p):
        ln = ln.strip()
        if not ln or ln.startswith('name\t'): continue
        n, v = ln.split('\t'); d[n] = float(v)
    return d
ap = argparse.ArgumentParser(); ap.add_argument('--seconds', type=float, required=True)
ap.add_argument('--frames', type=int, required=True); ap.add_argument('--premise', required=True)
a = ap.parse_args(); p = premise(a.premise)
ms = round(a.seconds / a.frames * 1000.0, 1)
verdict = 'GREEN' if ms <= p['max_ms_per_frame'] else 'RED'
print('MEASURED wall_ms_per_frame=%.1f max_ms_per_frame=%.1f verdict=%s' % (ms, p['max_ms_per_frame'], verdict))
bad = 0
if abs(a.seconds - p['wall_seconds']) > 1e-9: print('MISMATCH wall_seconds expected=%.2f measured=%.2f' % (p['wall_seconds'], a.seconds)); bad = 1
if a.frames != int(p['frames']): print('MISMATCH frames expected=%d measured=%d' % (int(p['frames']), a.frames)); bad = 1
if abs(ms - p['wall_ms_per_frame']) > 0.05: print('MISMATCH wall_ms_per_frame expected=%.1f measured=%.1f' % (p['wall_ms_per_frame'], ms)); bad = 1
if verdict != 'RED': print('MISMATCH verdict expected=RED measured=%s' % verdict); bad = 1
if bad: sys.exit(1)
print('OK premise verified: the recorded wall is red today')
