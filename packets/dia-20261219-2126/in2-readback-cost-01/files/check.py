import re, sys, argparse
def premise(p):
    d = {}
    for ln in open(p):
        ln = ln.strip()
        if not ln or ln.startswith('name\t'):
            continue
        n, v = ln.split('\t')
        d[n] = float(v)
    return d
ap = argparse.ArgumentParser()
ap.add_argument('--line', required=True)
ap.add_argument('--premise', required=True)
a = ap.parse_args()
p = premise(a.premise)
text = open(a.line).read()
m = re.search(r'readback=([0-9.]+)', text)
if not m:
    print('MISSING readback= in the recorded line')
    sys.exit(1)
measured = float(m.group(1))
verdict = 'GREEN' if measured <= p['max_ms'] else 'RED'
print('MEASURED readback_ms=%.1f max_ms=%.1f verdict=%s' % (measured, p['max_ms'], verdict))
if abs(measured - p['readback_ms']) > 1e-9:
    print('MISMATCH readback_ms expected=%.1f measured=%.1f' % (p['readback_ms'], measured))
    sys.exit(1)
if verdict != 'RED':
    print('MISMATCH verdict expected=RED measured=%s' % verdict)
    sys.exit(1)
print('OK premise verified: the recorded line is red today')
