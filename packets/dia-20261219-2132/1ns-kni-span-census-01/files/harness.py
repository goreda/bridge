import json, sys
set_ = json.load(open(sys.argv[1]))
per = [sum(1 for t in g["d"].split() if t in ("C", "L", "Q")) for g in set_["glyphs"]]
print("glyphs=%d" % len(set_["glyphs"]))
print("spans_total=%d" % sum(per))
print("spans_min=%d" % min(per))
print("spans_max=%d" % max(per))
print("curve_spans=%d" % sum(1 for g in set_["glyphs"] for t in g["d"].split() if t == "C"))
print("line_spans=%d" % sum(1 for g in set_["glyphs"] for t in g["d"].split() if t == "L"))
