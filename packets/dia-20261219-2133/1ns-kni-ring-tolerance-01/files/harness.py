import json, sys, math
d=json.load(open(sys.argv[1])); arm=json.load(open(sys.argv[2]))
def bulge(pts,R): return max(math.hypot(x,y)-R for x,y in pts)
a=bulge(d["scale_a"]["points"],d["scale_a"]["radius"]); b=bulge(d["scale_b"]["points"],d["scale_b"]["radius"])
diff=abs(a-b/2.0); print("diff_px=%.3f"%diff)
for tol in (0.0001,0.001,0.1,0.5): print("tol=%.4f shipped=%s"%(tol,"PASS" if diff<=tol else "FAIL"))
armdiff=abs(bulge(arm["scale_a"]["points"],arm["scale_a"]["radius"])-bulge(arm["scale_b"]["points"],arm["scale_b"]["radius"])/2.0)
print("arm_diff_px=%.3f"%armdiff)
for tol in (0.0001,0.001,0.1,0.5): print("tol=%.4f arm=%s"%(tol,"PASS" if armdiff<=tol else "FAIL"))
