import json, sys
set_ = json.load(open(sys.argv[1]))
def parse(d):
    toks = d.split(); start = None; spans = []; i = 0
    while i < len(toks):
        c = toks[i]
        if c == "M":
            start = (float(toks[i+1]), float(toks[i+2])); i += 3
        elif c == "C":
            spans.append({"start": start,
                          "c1": (float(toks[i+1]), float(toks[i+2])),
                          "c2": (float(toks[i+3]), float(toks[i+4])),
                          "e":  (float(toks[i+5]), float(toks[i+6]))})
            start = spans[-1]["e"]; i += 7
        else:
            i += 1
    return spans
def degenerate(s): return s["c1"] == s["c2"]
distinct = set(); kept = set(); deg = 0; raw = 0
for g in set_["glyphs"]:
    spans = parse(g["d"])
    if not spans:
        continue
    raw += 1 + 3 * len(spans)
    distinct.add(spans[0]["start"]); kept.add(spans[0]["start"])
    for s in spans:
        distinct.update([s["c1"], s["c2"], s["e"]])
        if degenerate(s):
            deg += 1
            kept.add(s["e"])
        else:
            kept.update([s["c1"], s["c2"], s["e"]])
print("glyphs=%d" % len(set_["glyphs"]))
print("points_raw=%d" % raw)
print("nodes_distinct=%d" % len(distinct))
print("degenerate_spans=%d" % deg)
print("nodes_after_cleanup=%d" % len(kept))
if len(kept) != len(distinct):
    print("MISMATCH cleanup changed the node count: %d -> %d" % (len(distinct), len(kept))); sys.exit(1)
print("OK cleanup keeps the node count")
