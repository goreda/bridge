import json, sys, os, math
sp=json.load(open(sys.argv[1])); force=os.environ.get("KN_FORCE_SPAN","0")=="1"
def fmt(s, forced=False):
    pts=[[p[0], p[1]+2.0] for p in s["pts"]] if (forced and s["i"]==1) else s["pts"]
    return "%d:%s %s" % (s["i"], s["type"], " ".join("%.1f,%.1f"%(p[0],p[1]) for p in pts))
base=[fmt(s) for s in sp["spans"]]; out=[fmt(s, force) for s in sp["spans"]]
def geom(line):
    body=line.split(" ",1)[1].split()[1:]
    return [(float(a),float(b)) for a,b in (p.split(",") for p in body)]
diff_idx=[i for i,(a,b) in enumerate(zip(base,out)) if a!=b]
print("differing_lines=%d" % len(diff_idx))
print("differing_span=%s" % (",".join(map(str,diff_idx)) if diff_idx else "none"))
maxdelta=0.0; where=None
for i,(a,b) in enumerate(zip(base,out)):
    ga,gb=geom(a),geom(b)
    if len(ga)!=len(gb): continue
    d=max(math.hypot(x1-x2,y1-y2) for (x1,y1),(x2,y2) in zip(ga,gb))
    if d>maxdelta: maxdelta, where = d, i
print("geometry_delta_px=%.1f" % maxdelta)
print("geometry_span=%s" % ("none" if where is None else where))
if force and (len(diff_idx)!=1 or where!=1 or abs(maxdelta-2.0)>1e-6):
    print("MISMATCH force mode must move one span's geometry by 2.0 px"); sys.exit(1)
if not force and diff_idx:
    print("MISMATCH force off changed %d lines" % len(diff_idx)); sys.exit(1)
print("OK")
