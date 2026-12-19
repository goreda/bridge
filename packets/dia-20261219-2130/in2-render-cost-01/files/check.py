import re, sys, argparse
def premise(p):
    d = {}
    for ln in open(p):
        ln = ln.strip()
        if not ln or ln.startswith('name\t'):
            continue
        n, v = ln.split('\t'); d[n] = float(v)
    return d
ap = argparse.ArgumentParser(); ap.add_argument('--line', required=True); ap.add_argument('--premise', required=True)
a = ap.parse_args(); p = premise(a.premise)
text = open(a.line).read()
r = re.search(r'render=([0-9.]+)', text); b = re.search(r'readback=([0-9.]+)', text)
if not r or not b:
    print('MISSING render= or readback= in the recorded line'); sys.exit(1)
render = float(r.group(1)); readback = float(b.group(1)); combined = round(render + readback, 1)
verdict = 'GREEN' if combined <= p['max_ms'] else 'RED'
print('MEASURED render_ms=%.1f readback_ms=%.1f combined_ms=%.1f max_ms=%.1f verdict=%s' % (render, readback, combined, p['max_ms'], verdict))
bad = 0
if abs(render - p['render_ms']) > 1e-9:
    print('MISMATCH render_ms expected=%.1f measured=%.1f' % (p['render_ms'], render)); bad = 1
if abs(combined - p['combined_ms']) > 1e-9:
    print('MISMATCH combined_ms expected=%.1f measured=%.1f' % (p['combined_ms'], combined)); bad = 1
if verdict != 'RED':
    print('MISMATCH verdict expected=RED measured=%s' % verdict); bad = 1
if bad: sys.exit(1)
print('OK premise verified: render plus readback is red today')
