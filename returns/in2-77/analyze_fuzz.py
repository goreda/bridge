#!/usr/bin/env python3
"""in2-77: stage-by-stage differential of the generated files. Input out/fuzz-s{0..3}_{6,5}.txt. Prints counts by (kind, stage, tag class) and writes changed-cases.tsv."""
import sys, re, collections, hashlib
def load(p):
    d = collections.OrderedDict()
    for l in open(p, encoding="utf-8", errors="replace").read().split("\n"):
        if not l: continue
        k, i, tags, valid, res = l.split("|", 4); d[(k, int(i))] = (tags, valid, res)
    return d
S = {s: load(f"out/fuzz-s{s}_6.txt") for s in range(4)}
S5 = {s: load(f"out/fuzz-s{s}_5.txt") for s in range(4)}
print("Swift 6 vs Swift 5 identical per stage:", {s: S[s] == S5[s] for s in range(4)})
card = {("SRT", 1): "R7 (in2-69)", ("SRT", 2): "counter (in2-72)", ("SRT", 3): "invalid timing (in2-74)", ("ASS", 1): "R1 (in2-67)", ("ASS", 2): "R2/R5/R6 (in2-68)", ("ASS", 3): "dup Text (in2-70)"}
def okcues(res):  # cue part only, index dropped, for SRT
    return res
changed = []
for key, (tags, valid, r0) in S[0].items():
    prev = r0
    for s in (1, 2, 3):
        cur = S[s][key][2]
        if cur != prev: changed.append((key, s, tags, valid, prev, cur))
        prev = cur
cnt = collections.Counter((k[0], s) for (k, s, *_ ) in changed)
print("transitions by (kind, stage):", dict(cnt))
# per-file: changed between s0 and s3
net = [(k, t, v) for k, (t, v, r) in S[0].items() if S[3][k][2] != r]
print("files whose result differs s0 -> s3:", collections.Counter(k[0] for k, t, v in net), " out of", collections.Counter(k[0] for k in S[0]))
v1 = collections.Counter(); v1c = collections.Counter()
for k, (t, v, r) in S[0].items():
    if v == "1":
        v1[k[0]] += 1
        if S[3][k][2] != r: v1c[k[0]] += 1
print("valid-set files:", dict(v1), "changed s0->s3:", dict(v1c))
with open("changed-cases.tsv", "w") as f:
    for (k, s, tags, valid, a, b) in changed: f.write(f"{k[0]}\t{k[1]}\tstage{s}\t{card[(k[0], s)]}\t{tags}\tvalid={valid}\n")
# class by tag prefix
bytag = collections.Counter()
for (k, s, tags, valid, a, b) in changed:
    t = [x for x in tags.split() if not re.match(r"c\d+$", x)]
    bytag[(k[0], s, t[0] if t else "-" , re.sub(r"\d+$", "", t[1]) if len(t) > 1 else "")] += 1
for kk, v in sorted(bytag.items()): print(kk, v)
