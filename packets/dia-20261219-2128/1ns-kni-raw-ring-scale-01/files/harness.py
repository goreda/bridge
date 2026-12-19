import json, sys, math
d = json.load(open(sys.argv[1]))
def bulge(pts, R): return max(math.hypot(x, y) - R for x, y in pts)
a = bulge(d["scale_a"]["points"], d["scale_a"]["radius"])
b = bulge(d["scale_b"]["points"], d["scale_b"]["radius"])
half = b / 2.0
print("bulge_a_px=%.3f" % a)
print("bulge_b_px=%.3f" % b)
print("bulge_b_half_px=%.3f" % half)
diff = abs(a - half)
print("diff_px=%.3f" % diff)
if diff > 0.001:
    print("MISMATCH the same ring differs between scales by %.3f px" % diff); sys.exit(1)
print("OK the same ring reads the same at both scales")
