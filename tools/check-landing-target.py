#!/usr/bin/env python3
"""Rule 187: a card packet carries at least one landing target - repo, path, symbol.

A card without a landing target cannot be answered by anyone: the tree owner is asked "is this in
the tree" with nothing to grep for, and the answer comes back "belirsiz", which is not an answer.
So the intake refuses the packet instead of the reader guessing later.

A target is three things in the packet text: a repo name (gorav, gor, middots, in2tinct), a file path
with an extension, and a symbol (a backticked identifier). A row whose packet has no such triple is
red unless its card is named in tools/no-landing-target-baseline.txt, the frozen set counted when the
rule went in; that file shrinks each melt round and the gate is fully red at zero.
"""
import argparse
import pathlib
import re
import subprocess
import sys

LIVE = {"dispatched", "placed", "sent", "ready", "held", "returned", "returned-unlanded",
        "landed", "accepted", "parked", ""}
REPO = re.compile(r"\b(gorav|middots|in2tinct|gor)\b")
PATH = re.compile(r"(?:Sources/)?[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:swift|py|ts|tsx|js|json|md|tsv)")
SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_.]{3,40})`")
NOT_A_SYMBOL = (".swift", ".py", ".ts", ".md", ".json", ".tsv", ".sh")


_TREE = None
_TEXTS = {}


def packet_text(card):
    """One ls-tree for the run, then one cat-file --batch for the blobs it needs."""
    global _TREE
    if card in _TEXTS:
        return _TEXTS[card]
    if _TREE is None:
        out = subprocess.run(["git", "ls-tree", "-r", "--name-only", "origin/main"], capture_output=True, text=True).stdout
        _TREE = out.split("\n")
    picks = sorted(f for f in _TREE if f.endswith((f"/{card}/TASK.md", f"/{card}/SPEC.md", f"/{card}/pins.tsv", f"/{card}/MANIFEST.tsv")))[-6:]
    if not picks:
        # a packet cut in the working tree is not on origin yet; read it from disk so a pre-cut row is measurable
        local = sorted(pathlib.Path("packets").glob(f"*/{card}/TASK.md")) + sorted(pathlib.Path("packets").glob(f"*/{card}/SPEC.md")) + sorted(pathlib.Path("packets").glob(f"*/{card}/pins.tsv")) + sorted(pathlib.Path("packets").glob(f"*/{card}/MANIFEST.tsv"))
        if local:
            text = ""
            for f in local[-6:]:
                text += f.read_text(encoding="utf-8", errors="replace")
            _TEXTS[card] = text
            return text
    text = ""
    if picks:
        want = "".join(f"origin/main:{f}\n" for f in picks)
        r = subprocess.run(["git", "cat-file", "--batch"], input=want, capture_output=True, text=True)
        text = r.stdout
    _TEXTS[card] = text
    return text


def has_target(text):
    paths = [p for p in PATH.findall(text) if not p.startswith(("packets/", "files/"))]
    syms = [s for s in SYM.findall(text) if not s.endswith(NOT_A_SYMBOL)]
    return bool(paths) and bool(REPO.search(text)) and bool(syms)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    ap.add_argument("--baseline", default="tools/no-landing-target-baseline.txt")
    a = ap.parse_args()
    text = pathlib.Path(a.dispatch).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {k: n for n, k in enumerate(head)}
    frozen = set()
    bp = pathlib.Path(a.baseline)
    if bp.exists():
        frozen = {l.split("\t")[0].strip() for l in bp.read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}
    with_t = no_t = 0
    bad = []
    for line in lines[1:]:
        row = line.split("\t")
        card = row[idx["card"]].strip()
        first = (row[idx["status"]].strip().split() or [""])[0].strip(";,")
        if first not in LIVE:
            continue
        if has_target(packet_text(card)):
            with_t += 1
            continue
        no_t += 1
        if card in frozen:
            continue
        bad.append(card)
    for card in bad:
        print(f"NO_LANDING_TARGET {card}")
    print(f"landing_target live_rows={with_t + no_t} with_target={with_t} without={no_t} baselined={no_t - len(bad)} violations={len(bad)}")
    if bad:
        print("LANDING_TARGET_RED")
        return 1
    print("LANDING_TARGET_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
