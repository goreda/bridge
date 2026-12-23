#!/usr/bin/env python3
"""Rule 187: a card packet carries at least one landing target - repo, path, symbol.

A card without a landing target cannot be answered by anyone: the tree owner is asked "is this in
the tree" with nothing to grep for, and the answer comes back "belirsiz", which is not an answer.
So the intake refuses the packet instead of the reader guessing later.

A target is three things in the packet text: a repo name (gorav, gor, middots, in2tinct, bridge), a file
path with an extension, and a symbol (a backticked identifier). A card in the private-card format has no public card text,
so its DISPATCH row carries the declaration instead: `Landing target: private assignment <file>`, resolved by existence and
identity in the desk's private directory - the file is there and it names the same card. A bridge target is resolved rather than
matched: the path must be in the bridge tree and the symbol must be in that file, so a bridge card with an
invented target fails the same way a product card with no target does. The product repos are not cloned
here, so for those the triple is matched and the owner answers it. A row whose packet has no such triple is
red unless its card is named in tools/no-landing-target-baseline.txt, the frozen set counted when the
rule went in; that file shrinks each melt round and the gate is fully red at zero.
"""
import argparse
import os
import pathlib
import re
import subprocess
import sys

# A row written under the private-landing format is in scope whether it is dispatched or landed: the rule's value is highest
# after a card lands, because that is when someone wants to find what it became. Rows written before the format are the
# baseline's business, not this set's.
LIVE = {"dispatched", "placed", "sent", "ready", "held", "returned", "returned-unlanded",
        "landed", "accepted", "parked", "returned-accepted", "landed-verified", ""}
REPO = re.compile(r"\b(gorav|middots|in2tinct|gor|bridge)\b")
PRODUCT_REPO = re.compile(r"\b(gorav|middots|in2tinct|gor)\b")
BRIDGE_REPO = re.compile(r"\bbridge\b")
PATH = re.compile(r"(?:Sources/)?[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:swift|py|ts|tsx|js|json|md|tsv)")
SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_.]{3,40})`")
NOT_A_SYMBOL = (".swift", ".py", ".ts", ".md", ".json", ".tsv", ".sh")
# A bridge record names its rows and its files, and those carry hyphens: `returned-accepted`, `packets/...`. The
# product symbol form stays as it was; this wider form is used only where a bridge target is resolved.
PRIVATE_DECL = re.compile(r"(?i)landing target:\s*private assignment(?:\s+`?([A-Za-z0-9_./-]+)`?)?")
# Rule 187 has two legal shapes. Shape 1 publishes the target: a repo, a path and a symbol, or the private assignment file
# whose contents carry them. Shape 2 is for a card whose target cannot be published at all: the row names the repo, refers to
# the private record the desk holds, and records why the target is not public. The gate cannot verify a shape-2 landing - that
# is the guarantee a shape-2 card gives up - so it checks the three things it can: a repo, a reference, and a reason.
PRIVATE_LANDING = re.compile(r"(?i)landing target:\s*private\b(?!\s+assignment)")
PRIVATE_REF = re.compile(r"`desk:card/([A-Za-z0-9_.\-]+)`")
PRIVATE_REASON = re.compile(r"(?i)\breason:\s*\S")
# Where the desk keeps a card's private half. The gate does not read the contents for secrets; it checks that the file the
# declaration names exists and that it names the same card. A declaration that cannot be false is not a check.
PRIVATE_DIR = pathlib.Path(os.environ.get("DESK_PRIVATE_DIR", str(pathlib.Path.home() / "desk-private")))
BRIDGE_SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_.-]{3,60})`")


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


_BRIDGE_TREE = None


def bridge_tree():
    global _BRIDGE_TREE
    if _BRIDGE_TREE is None:
        out = subprocess.run(["git", "ls-tree", "-r", "--name-only", "origin/main"],
                             capture_output=True, text=True).stdout
        _BRIDGE_TREE = set(out.split("\n"))
    return _BRIDGE_TREE


def bridge_resolves(paths, syms):
    """A bridge target the bridge cannot answer is not a target: the path is in the tree and the symbol is in the file."""
    tree = bridge_tree()
    for path in paths:
        if path not in tree:
            continue
        text = subprocess.run(["git", "show", "origin/main:" + path], capture_output=True, text=True).stdout
        for sym in syms:
            if sym in text:
                return True
    return False


def private_assignment_resolves(card, name):
    """The declared private assignment exists in the desk's private directory and names this card."""
    if not card or not name:
        return False
    for cand in (PRIVATE_DIR / name, PRIVATE_DIR / (name + ".md")):
        if cand.is_file():
            try:
                return card in cand.read_text(encoding="utf-8", errors="replace")
            except OSError:
                return False
    return False


def has_target(text, card=None, repo=None):
    # A card whose private half carries the target declares the file it lives in, and the gate checks that the file exists
    # and names the same card. Any card can write the sentence; only a card with a real private half passes it.
    if PRIVATE_LANDING.search(text):
        # Shape 2. It counts only with a repo, a reference the desk holds, and a reason on the row: no path, no symbol, no
        # hash of either. An empty repo makes it a sentence rather than a declaration, so it does not count.
        ref = PRIVATE_REF.search(text)
        # The reference has one legal form, desk:card/<card-name>, and it must name the card whose row this is: a reference
        # that points at some other record, or at a bare filename that may correspond to nothing, is not a reference.
        return bool((repo or "").strip() and ref and (card is None or ref.group(1) == card)
                    and PRIVATE_REASON.search(text))
    decl = PRIVATE_DECL.search(text)
    if decl:
        named = decl.group(1)
        if named:
            return private_assignment_resolves(card, named)
        # The row names no file, which rule 187 allows when the name would not be derivable from public material. The gate
        # still has something to check: the standard names a card produces must exist and must name this card.
        return any(private_assignment_resolves(card, cand)
                   for cand in ("PRIVATE-CARD-%s.md" % card, "PRIVATE-ASSIGNMENT-%s.md" % card))
    paths = [p for p in PATH.findall(text) if not p.startswith(("packets/", "files/"))]
    syms = [s for s in SYM.findall(text) if not s.endswith(NOT_A_SYMBOL)]
    if not paths or not REPO.search(text):
        return False
    if PRODUCT_REPO.search(text):
        return bool(syms)
    bridge_syms = [s for s in BRIDGE_SYM.findall(text) if not s.endswith(NOT_A_SYMBOL)]
    return bridge_resolves(paths, bridge_syms)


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
        row_text = row[idx["status"]] if idx.get("status") is not None and len(row) > idx["status"] else ""
        repo = row[idx["target_tree"]].strip() if "target_tree" in idx and len(row) > idx["target_tree"] else ""
        if has_target(packet_text(card) + "\n" + row_text, card, repo):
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
