import re, sys, argparse
ap=argparse.ArgumentParser(); ap.add_argument('--line', required=True); a=ap.parse_args()
t=open(a.line).read(); m=re.search(r'sws=([0-9.]+)', t)
if not m: print('MISSING sws= in the encoder-cost line'); sys.exit(1)
sws=float(m.group(1)); verdict='GREEN' if sws<=5 else 'RED'
print('MEASURED sws_ms=%.1f max_ms=5.0 verdict=%s'%(sws,verdict))
if verdict!='RED': print('MISMATCH verdict expected=RED measured=%s'%verdict); sys.exit(1)
print('OK premise verified: the conversion pass is over its ceiling today')
