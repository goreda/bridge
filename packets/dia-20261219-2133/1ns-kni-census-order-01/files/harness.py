import json, sys
def census(p):
    s=json.load(open(p)); per=[sum(1 for t in g["d"].split() if t in ("C","L","Q")) for g in s["glyphs"]]
    return {"glyphs":len(s["glyphs"]),"spans_total":sum(per),"spans_min":min(per),"spans_max":max(per),"ids":sorted(g["id"] for g in s["glyphs"])}
a=census(sys.argv[1]); b=census(sys.argv[2])
for k in ("glyphs","spans_total","spans_min","spans_max"): print("%s_a=%s %s_b=%s"%(k,a[k],k,b[k]))
same=all(a[k]==b[k] for k in ("glyphs","spans_total","spans_min","spans_max")) and a["ids"]==b["ids"]
print("same_ids=%d"%(1 if a["ids"]==b["ids"] else 0)); print("order_independent=%d"%(1 if same else 0))
if not same: print("MISMATCH the census depends on the glyph order"); sys.exit(1)
print("OK the census is order independent")
