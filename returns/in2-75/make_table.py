#!/usr/bin/env python3
"""in2-75: one table from log-measure-in2-75.txt. Cell = pts where the seek lands (* = the first packet)."""
import re
rows = []; cur = None
for l in open("log-measure-in2-75.txt"):
    m = re.match(r"# (\S+) codec=\S+ time_base=\S+ start_time=\S+ first3 pts=(\[.*\])", l)
    if m: cur = {"name": m.group(1), "first3": m.group(2), "t": {}}; rows.append(cur); continue
    m = re.match(r"\s+(seek\S*)\s+target\s+\S+ lands pts\s+(\S+) first\? (\S+)\s+\| seek\+newctx: (.*)", l)
    if m and cur: cur["t"][m.group(1)] = (m.group(2) + ("*" if m.group(3) == "YES" else ""), m.group(4).strip())
cols = ["seek0", "seek_start_time", "seek_firstpkt", "seek_neg", "seek0_anyframe", "seek0_fwd"]
print("| file | first 3 pts | seek(0) | seek(start_time) | seek(first pts) | seek(-2^40) | seek(0) any_frame | seek(0) forward | seek+newctx after seek(0) | after seek(-2^40) |")
print("|---|---|---|---|---|---|---|---|---|---|")
for r in rows:
    t = r["t"]
    sh = lambda s: "ID" if s == "ID" else ("DIFF" + s.split("len")[1] if s.startswith("DIFF") else s)
    print(f"| {r['name']} | {r['first3']} | " + " | ".join(t[c][0] for c in cols) + f" | {sh(t['seek0'][1])} | {sh(t['seek_neg'][1])} |")
