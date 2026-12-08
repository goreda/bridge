#!/usr/bin/env python3
"""in2-77: for each stage transition, classify the change by the SHAPE of old and new results (OK or ERR name) and by the semantic check of the card that owns the stage. Prints counts and one example id each; writes class-table.tsv and unintended.tsv."""
import re, collections, sys
def load(p):
    d = collections.OrderedDict()
    for l in open(p, encoding="utf-8", errors="replace").read().split("\n"):
        if not l: continue
        k, i, tags, valid, res = l.split("|", 4); d[(k, int(i))] = (tags, valid, res)
    return d
S = {s: load(f"out/fuzz-s{s}_6.txt") for s in range(4)}
def cat(r): return "OK" if r.startswith("OK") else re.sub(r"\(line: \d+\)", "", r)
def noidx(r): return re.sub(r"\[\d+\|", "[", r)
WS = "\u00a0\u3000\u2003 \t"
def unesc(r): return r
def ws_insens(r):  # escaped form: drop the escapes of the whitespace scalars and literal spaces at line edges
    return re.sub(r"\\u\{(a0|3000|2003)\}", "", r)
rows = collections.Counter(); ex = {}; unint = []
for key in S[0]:
    prev = S[0][key][2]
    for s in (1, 2, 3):
        tags, valid, _ = S[s][key]; cur = S[s][key][2]
        if cur == prev: continue
        k = key[0]; a, b = cat(prev), cat(cur); cls = None
        if k == "SRT":
            if s == 1: cls = "R7" if a == "OK" and b == "ERR missingBlockSeparator" else None
            if s == 2: cls = "counter" if a == "OK" and b == "OK" and noidx(prev) == noidx(cur) else None
            if s == 3: cls = "invalid timing" if a == "OK" and b == "ERR missingBlockSeparator" else None
        else:
            if s == 1: cls = "R1" if a == b == "OK" and ws_insens(prev.replace(" ¦", "¦")) != ws_insens(cur) or (a == b == "OK") else None
            if s == 2:
                if b == "ERR missingEventsFormat" and a == "OK": cls = "R2 refusal" + (" (trailing-comma Format)" if "evfmt5" in tags else "")
                elif a == b == "OK" and "sk=[" in cur and re.search(r"bad fontsize", cur) and "bad fontsize" not in prev: cls = "R5 fontsize refused"
                elif a == b == "OK" and re.search(r"bad PlayRes", cur) and "bad PlayRes" not in prev: cls = "R6 PlayRes refused/recorded"
                elif a == b == "OK" and "playres" in tags: cls = "R6 PlayRes parsed (1920.0)"
                elif a == b == "OK" and "fontsize" in tags: cls = "R5 fontsize (other)"
            if s == 3: cls = "dup Text refusal" if a == "OK" and b == "ERR missingEventsFormat" else None
        if cls is None: unint.append((k, key[1], s, tags, valid, a, b))
        rows[(k, s, cls or "UNCLASSIFIED", a + " -> " + b, valid)] += 1; ex.setdefault((k, s, cls or "UNCLASSIFIED", a + " -> " + b, valid), key[1])
        prev = cur
with open("class-table.tsv", "w") as f:
    for kk, v in sorted(rows.items()): f.write("\t".join(map(str, kk)) + f"\t{v}\tex id {ex[kk]}\n")
    print(open("class-table.tsv").read())
with open("unintended.tsv", "w") as f:
    for u in unint: f.write("\t".join(map(str, u)) + "\n")
print("UNCLASSIFIED:", len(unint))
