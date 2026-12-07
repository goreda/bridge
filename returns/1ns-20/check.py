#!/usr/bin/env python3
"""1ns-20: check each BEFORE block of returns/1ns-13/M1B-WIRING.md against snapshots/LATEST/gorav/Sources.
Usage (from repo root): python3 returns/1ns-20/check.py
Read-only. Whitespace-exact line comparison at the stated line range. AFTER blocks are not applied."""
import re, hashlib, sys
DOC = "returns/1ns-13/M1B-WIRING.md"
SRC = "snapshots/LATEST/gorav/Sources/"
FILES = {"E": "GorAVEmbeddedShell/GorAVEmbeddedSession.swift",
         "P": "GorAVPlaybackCore/PlaybackCore.swift",
         "S": "GorAVSeekComposition/SeekComposition.swift"}
lines_of = {}
for k, v in FILES.items():
    raw = open(SRC + v, "rb").read()
    lines_of[k] = raw.decode("utf-8").split("\n")
    print(f"{k} {v} sha256={hashlib.sha256(raw).hexdigest()} lines={raw.count(10)}")
doc = open(DOC, encoding="utf-8").read().split("\n")
# row label = nearest preceding "## " heading
rows, cur, i = [], "Preconditions", 0
while i < len(doc):
    ln = doc[i]
    if ln.startswith("## "):
        cur = ln[3:].split(":")[0].strip()
    if ln.startswith("```"):
        j = i + 1
        blk = []
        while j < len(doc) and not doc[j].startswith("```"):
            blk.append(doc[j]); j += 1
        if blk and blk[0].lstrip().startswith("// BEFORE"):
            rows.append((cur, i + 2, blk))
        i = j
    i += 1
tbl, ok, total = [], 0, 0
for row, docline, blk in rows:
    hdr = blk[0]
    m = re.match(r"\s*// BEFORE \(([A-Z]):(\d+)(?:-(\d+))?\)", hdr)
    if not m:
        tbl.append((row, "-", "NOT CHECKABLE", f"header '{hdr.strip()}' has no file:line range; no verbatim text to compare (doc line {docline})"))
        total += 1
        continue
    f, a, b = m.group(1), int(m.group(2)), int(m.group(3) or m.group(2))
    body = []
    for l in blk[1:]:
        if l.lstrip().startswith("// AFTER"): break
        body.append(l)
    while body and body[-1].strip() == "": body.pop()
    total += 1
    snap = lines_of[f][a - 1:b]
    loc = f"{f}:{a}-{b}" if b != a else f"{f}:{a}"
    if body == snap:
        ok += 1
        tbl.append((row, loc, "match", f"{len(body)} line(s) identical"))
        continue
    why = f"block has {len(body)} line(s), stated range has {b-a+1}"
    for k in range(max(len(body), len(snap))):
        x = body[k] if k < len(body) else "<none>"
        y = snap[k] if k < len(snap) else "<none>"
        if x != y:
            why += f"; first diff at block line {k+1} (snapshot line {a+k}): BEFORE=`{x}` SNAPSHOT=`{y}`"
            break
    tbl.append((row, loc, "mismatch", why))
print("| row | file:line | result | detail |\n| --- | --- | --- | --- |")
for r in tbl: print("| " + " | ".join(x.replace("|", "\\|") for x in r) + " |")
print(f"matched {ok} of {total}")
