import re, sys, argparse
ap = argparse.ArgumentParser(); ap.add_argument('--line', required=True); a = ap.parse_args()
text = open(a.line).read()
m = re.search(r'expectedEncode: Optional\(gor\.PhotonEncodeRaster\(width: (\d+), height: (\d+)\)\)', text)
o = re.search(r'observedRender: gor\.PhotonLookRaster\.ObservedRender\(width: (\d+), height: (\d+)', text)
if not m or not o:
    print('MISSING expectedEncode or observedRender in the plan line'); sys.exit(1)
ew, eh = m.groups(); ow, oh = o.groups()
verdict = 'GREEN' if (ew, eh) == (ow, oh) else 'RED'
print('MEASURED expected=%sx%s observed=%sx%s verdict=%s' % (ew, eh, ow, oh, verdict))
if verdict != 'RED':
    print('MISMATCH verdict expected=RED measured=%s' % verdict); sys.exit(1)
print('OK premise verified: the render comes back smaller than the plan asks for')
