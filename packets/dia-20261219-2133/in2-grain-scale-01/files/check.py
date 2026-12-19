import re, sys, argparse
ap=argparse.ArgumentParser(); ap.add_argument('--line', required=True); a=ap.parse_args()
t=open(a.line).read()
m=re.search(r'Grain\(sourceH: Optional\(([\d.]+)\), outputH: Optional\(([\d.]+)\), effectiveH: Optional\(([\d.]+)\)', t)
if not m: print('MISSING the grain block in the plan line'); sys.exit(1)
s,o,e=(float(x) for x in m.groups()); distinct=len({s,o,e})
verdict='RED' if distinct>1 else 'GREEN'
print('MEASURED sourceH=%.0f outputH=%.0f effectiveH=%.0f distinct_heights=%d verdict=%s'%(s,o,e,distinct,verdict))
if verdict!='RED': print('MISMATCH verdict expected=RED measured=%s'%verdict); sys.exit(1)
print('OK premise verified: the grain block names three different heights today')
