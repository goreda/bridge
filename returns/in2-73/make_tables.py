#!/usr/bin/env python3
"""in2-73: builds the two tables from log-measure-in2-73.txt and log-measure-variants.txt (reads logs, runs ffprobe for initial_padding). Prints markdown."""
import re, subprocess, collections, sys
FP = "/opt/instinct/media/bin/ffprobe"
def load(p):
    rows = collections.OrderedDict(); cur = None
    for l in open(p).read().split("=================== TABLE")[0].splitlines():
        m = re.match(r"# (\S+)", l)
        if m: cur = m.group(1); rows[cur] = {}; continue
        m = re.match(r"  (\S+)\s+pass1\s+(\d+) pass2\s+(\d+)\s+(.*)", l)
        if m and cur: rows[cur][m.group(1)] = m.group(4)
    return rows
def short(s):
    s = re.sub(r" \(first.*\)", "", s)
    s = re.sub(r"DIFF first \d+ max ([\d.]+) len([+-]\d+)", lambda m: f"DIFF len{m.group(2)}", s)
    return s.replace("HEAD", "H").replace(" len", " len")
def pad(path):
    o = subprocess.run([FP, "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=initial_padding", "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip()
    return o or "?"
R = load("log-measure-in2-73.txt"); R.update(load("log-measure-variants.txt"))
dirs = {"s102": "/tmp/in2-73-sig", "s71": "/tmp/in2-73-sig", "noi": "/tmp/in2-73-var", "sin": "/tmp/in2-73-var"}
def path(n): return ("/tmp/in2-73-var/" if n.startswith(("noise3", "sine6")) else "/tmp/in2-73-sig/") + n
print("TABLE A: file x method (pass 2 vs pass 1; ID bit-identical; H+n = n extra head samples; DIFF = other; len = pass2 minus pass1 samples)")
print("| file | init_pad | 71 method: prefix, seek 0, raw | 102 method: full+drain, seek 0, s16 | full, no drain, raw | prefix, seek to first pkt pts | full+drain, seek to first pkt pts |")
print("|---|---|---|---|---|---|---|")
order = [n for n in R if n.startswith("s102_")] + [n for n in R if n.startswith(("s71_", "s71d_"))] + [n for n in R if n.startswith(("noise3", "sine6"))]
for n in order:
    if re.match(r"s71_(aac_m4a|aac_mka)\.mkv|s71_opus_(ogg|mka)\.mkv|s102r", n): continue
    d = R[n]
    print(f"| {n} | {pad(path(n))} | {short(d['prefix/zero/raw'])} | {short(d['full_drain/zero/s16'])} | {short(d['full_nodrain/zero/raw'])} | {short(d['prefix/firstpkt/raw'])} | {short(d['full_drain/firstpkt/raw'])} |")
print("\nTABLE B: one variable at a time, from the 102 method (full+drain, seek 0, s16) toward the 71 method; files with initial_padding > 0")
cols = ["s102_mp3.mkv", "s102_ac3.mkv", "s102_opus.mkv", "s102_mp3.mp3", "s102_ac3.ac3"]
print("| variant | " + " | ".join(cols) + " |"); print("|---" * (len(cols) + 1) + "|")
for v in R[cols[0]]:
    print(f"| {v} | " + " | ".join(short(R[c][v]) for c in cols) + " |")
