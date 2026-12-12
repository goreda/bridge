#!/usr/bin/env python3
"""Which packets can be promoted to gorav main right now, and which cannot.

A card is promotable only when its packet ships a replacement file whose BASE is
byte-identical to the file in gorav main today. Anything else would silently revert
whatever else changed in that file since the packet was cut.

    python3 docs/bridge/promotable.py --gorav /tmp/gmain [--json]

Reads packets/**/TASK.md for the single `Sources/GorAV*/X.swift` it names, then looks
for `files/X.base.swift` and `files/X.patched.swift`. Verdicts:
  BASE=MAIN + delta      promotable
  BASE=MAIN + already    the packet's bytes are already in main
  base!=main             the packet was cut against an older file; NOT promotable
  no base file           nothing to prove the delta against; NOT promotable
"""
import argparse, glob, hashlib, json, os, re, subprocess, sys

def main_sha(gorav, path, cache={}):
    if path in cache:
        return cache[path]
    r = subprocess.run(["git", "-C", gorav, "show", "origin/main:" + path], capture_output=True)
    cache[path] = hashlib.sha256(r.stdout).hexdigest() if r.returncode == 0 else None
    return cache[path]

def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()

ap = argparse.ArgumentParser()
ap.add_argument("--gorav", required=True, help="a gorav clone whose origin/main is the target")
ap.add_argument("--packets", default="packets")
ap.add_argument("--json", action="store_true")
a = ap.parse_args()

rows = []
for task in glob.glob(os.path.join(a.packets, "**", "TASK.md"), recursive=True):
    d = os.path.dirname(task)
    t = open(task, errors="replace").read()
    paths = set(re.findall(r"Sources/GorAV[A-Za-z0-9_]*/[A-Za-z0-9_+.\-]+\.swift", t))
    if len(paths) != 1:
        continue
    dest = paths.pop()
    m = main_sha(a.gorav, dest)
    if not m:
        continue
    stem = os.path.basename(dest)[:-6]
    pat = [f for f in glob.glob(d + "/files/*.swift") if os.path.basename(f) == stem + ".patched.swift"]
    bas = [f for f in glob.glob(d + "/files/*.swift") if os.path.basename(f) == stem + ".base.swift"]
    if not pat:
        continue
    p, b = sha(pat[0]), (sha(bas[0]) if bas else None)
    if b is None:
        verdict = "no base file"
    elif b != m:
        verdict = "base!=main"
    else:
        verdict = "BASE=MAIN"
    rows.append({
        "card": os.path.basename(d), "dest": dest,
        "patched": p[:12], "base": (b or "-")[:12], "main": m[:12],
        "verdict": verdict,
        "state": "delta" if p != m else "already in main",
    })

rows.sort(key=lambda r: (r["verdict"] != "BASE=MAIN", r["dest"], r["card"]))
good = [r for r in rows if r["verdict"] == "BASE=MAIN" and r["state"] == "delta"]
if a.json:
    print(json.dumps({"promotable": good, "all": rows}, indent=2))
else:
    for r in rows:
        print("%-16s %-46s %s %s" % (r["card"], r["dest"], r["verdict"], r["state"]))
    print("\npromotable now: %d cards, %d distinct files" % (len(good), len({r["dest"] for r in good})))
    for f in sorted({r["dest"] for r in good}):
        print("   ", f, "->", ", ".join(r["card"] for r in good if r["dest"] == f))
sys.exit(0)
