import re, sys, argparse
ap=argparse.ArgumentParser(); ap.add_argument('--line', required=True); a=ap.parse_args()
t=open(a.line).read()
m=re.search(r'encoders ([A-Za-z0-9_+]+)', t)
if not m: print('MISSING the encoders field'); sys.exit(1)
enc=m.group(1); ok='videotoolbox' in enc
print('MEASURED encoders=%s videotoolbox=%d verdict=%s' % (enc, 1 if ok else 0, 'GREEN' if ok else 'RED'))
if ok:
    print('MISMATCH verdict expected=RED measured=GREEN'); sys.exit(1)
print('OK premise verified: the vendored build lists no videotoolbox encoder today')
