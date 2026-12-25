#!/usr/bin/env python3
"""Derive a card's clearance verdict at its pin instead of typing one.

Why a script: on 2026-12-25 `docs/DISPATCH.tsv` carried 1,026 `not-asked` cells out of 1,050 rows, so the cell measured
nothing - only the cards that reached a person were noticed, and the gate stood in the same place in front of every card.
A clearance is a calculation over three things a reader can re-run, not a sentence a seat writes:

  1. the pin carries the packet - the packet's own directory is in the pin's tree;
  2. the packet's MANIFEST matches its bytes, read at the pin rather than from a working tree;
  3. the card passes its shape check (`tools/check-card-shape.py`).

The verdict is `cleared <pin>` or `not-cleared <reason>`, and the reason comes from a closed set. A human writes the
exception, never the rule. Every check reads the pin, so the verdict does not change when the working tree does.

Usage:
  python3 tools/derive-clearance.py                 # every row whose clearance cell is not-asked and whose status reads as waiting
  python3 tools/derive-clearance.py --card <name> --pin <sha>
  python3 tools/derive-clearance.py --json
"""
import csv
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import re
import tarfile

REASONS = ("no-packet", "pin-does-not-carry-the-packet", "shape", "manifest", "unreadable-pin")
WAITING = ("ready", "placed", "cut", "dispatched")


def sh(*args):
    return subprocess.run(args, capture_output=True, text=True)


def packet_dirs(card):
    out = sh("git", "ls-tree", "-r", "-d", "--name-only", "origin/main", "packets").stdout
    return sorted(d for d in out.split("\n") if d.endswith("/" + card))


def manifest_findings(root, pdir):
    """Every file the MANIFEST names, read from the pin's own bytes, against the bytes and digest it declares.

    A packet cut before 2026-12-18 carries no MANIFEST.tsv: that is a format difference, not a defect, so it is reported
    as `absent` and the verdict says which checks it could make rather than pretending it made all three.
    """
    mpath = os.path.join(root, pdir, "MANIFEST.tsv")
    if not os.path.isfile(mpath):
        return "absent"
    rows = [l.split("\t") for l in open(mpath, encoding="utf-8").read().rstrip("\n").split("\n")]
    hdr, bad = rows[0], []
    try:
        pi, bi, si = hdr.index("path"), hdr.index("bytes"), hdr.index("sha256")
    except ValueError:
        return ["MANIFEST.tsv has no path/bytes/sha256 columns"]
    for r in rows[1:]:
        if len(r) <= max(pi, bi, si):
            bad.append("short row: %s" % (r[0][:40] if r else "empty"))
            continue
        p = os.path.join(root, pdir, r[pi])
        if not os.path.isfile(p):
            bad.append("missing: %s" % r[pi])
            continue
        b = open(p, "rb").read()
        if r[bi] and str(len(b)) != r[bi]:
            bad.append("bytes: %s (%s vs %s)" % (r[pi], len(b), r[bi]))
        if r[si] and hashlib.sha256(b).hexdigest() != r[si]:
            bad.append("sha256: %s" % r[pi])
    return bad


def verdict(card, pin):
    """One card, one pin, three checks, one word."""
    dirs = packet_dirs(card)
    if not dirs:
        return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "no-packet", "detail": []}
    pdir = dirs[-1]
    if not pin:
        return {"card": card, "pin": "", "verdict": "not-cleared", "reason": "pin-does-not-carry-the-packet",
                "packet": pdir, "detail": ["the row names no pin"]}
    # A packet carries its card in SPEC.md or, in the pre-2026-12-18 form, in TASK.md. Reading only SPEC.md reported
    # seven carried packets as uncarried on 2026-12-25, which is a defect in this check and not in the ledger.
    card_file = next((f for f in ("SPEC.md", "TASK.md")
                      if sh("git", "cat-file", "-e", "%s:%s/%s" % (pin, pdir, f)).returncode == 0), "")
    if not card_file:
        return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "pin-does-not-carry-the-packet",
                "packet": pdir, "detail": ["%s carries no %s/SPEC.md and no TASK.md" % (pin[:10], pdir)]}
    tmp = tempfile.mkdtemp(prefix="clearance-")
    arc = subprocess.run(["git", "archive", pin, pdir], capture_output=True)
    if arc.returncode != 0 or not arc.stdout:
        return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "unreadable-pin",
                "packet": pdir, "detail": [(arc.stderr or b"").decode()[:200]]}
    with tempfile.NamedTemporaryFile(suffix=".tar", delete=False) as fh:
        fh.write(arc.stdout)
        tpath = fh.name
    with tarfile.open(tpath) as tf:
        tf.extractall(tmp)
    os.unlink(tpath)

    mbad = manifest_findings(tmp, pdir)
    shape = sh("python3", "tools/check-card-shape.py", os.path.join(tmp, pdir))
    sout = (shape.stdout + shape.stderr).strip().split("\n")
    sbad = [l for l in sout if "FAIL" in l or "RED" in l or "Traceback" in l or "Error" in l]
    ok_shape = any("CARD_SHAPE_OK" in l for l in sout)

    if mbad not in ("absent", []):
        return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "manifest", "packet": pdir, "detail": mbad}
    if not ok_shape:
        # The shape check reads SPEC.md. A packet cut before 2026-12-18 carries its card in TASK.md, so the check cannot
        # be made there at all - and "could not measure" is its own answer, never a red and never a clean.
        if card_file == "TASK.md":
            cut = re.search(r"dia-(\d{8})-", pdir)
            when = cut.group(1) if cut else ""
            return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "shape-not-measured", "packet": pdir,
                    "detail": ["the card text is TASK.md (cut %s) and the shape check reads SPEC.md"
                               % (when[:4] + "-" + when[4:6] + "-" + when[6:8] if when else "date unknown")]}
        return {"card": card, "pin": pin, "verdict": "not-cleared", "reason": "shape", "packet": pdir,
                "detail": sbad[:3] or sout[:3]}
    # The verdict names the checks it could make. A row that says `cleared` and counts its checks cannot hide a check it
    # did not run, which is what a bare `cleared` did for the six pre-2026-12-18 packets on 2026-12-25.
    if mbad == "absent":
        cut = re.search(r"dia-(\d{8})-", pdir)
        when = cut.group(1) if cut else ""
        note = " (manifest absent in packet, cut %s%s)" % (
            when[:4] + "-" + when[4:6] + "-" + when[6:8] if when else "date unknown",
            ", before 2026-12-18" if when and when < "20261218" else "")
        return {"card": card, "pin": pin, "verdict": "cleared", "reason": "", "packet": pdir, "detail": [],
                "checks": "pin,shape", "note": note}
    return {"card": card, "pin": pin, "verdict": "cleared", "reason": "", "packet": pdir, "detail": [],
            "checks": "pin,shape,manifest", "note": ""}


def waiting_rows(path="docs/DISPATCH.tsv"):
    rows = list(csv.reader(open(path, encoding="utf-8"), delimiter="\t"))
    h = rows[0]
    ci, si = h.index("clearance"), h.index("status")
    cleared = {l.split("\t")[0].strip() for l in
               open("docs/bridge/CLEARANCE.tsv", encoding="utf-8").read().rstrip("\n").split("\n")[1:]}
    out = []
    for r in rows[1:]:
        if not r or len(r) <= max(ci, si):
            continue
        if r[ci].strip() != "not-asked":
            continue
        if not r[si].strip().lower().startswith(WAITING):
            continue
        out.append({"card": r[0].strip(), "pin": r[3].strip(), "has_clearance_row": r[0].strip() in cleared})
    return out


def main(argv):
    if "--card" in argv:
        card = argv[argv.index("--card") + 1]
        pin = argv[argv.index("--pin") + 1] if "--pin" in argv else ""
        res = [verdict(card, pin)]
    else:
        res = [verdict(w["card"], w["pin"]) for w in waiting_rows()]
        for r, w in zip(res, waiting_rows()):
            r["has_clearance_row"] = w["has_clearance_row"]

    if "--write" in argv:
        # The verdict writes itself; a person writes only the exception. Existing rows are never touched, and a card
        # that already has a row is skipped rather than rewritten.
        have = {l.split("\t")[0].strip() for l in
                open("docs/bridge/CLEARANCE.tsv", encoding="utf-8").read().rstrip("\n").split("\n")[1:]}
        stamp = subprocess.run(["date", "-u", "+%Y-%m-%dT%H:%M:%SZ"], capture_output=True, text=True).stdout.strip()
        added = 0
        with open("docs/bridge/CLEARANCE.tsv", "a", encoding="utf-8") as fh:
            for r in res:
                if r["verdict"] != "cleared" or r["card"] in have:
                    continue
                fh.write("%s\t%s\tdesk clearance\t%s\tCLEAR %s checks=%s%s: the pin carries the packet, the card passes "
                         "its shape check%s. Written by the check, not by a seat.\n"
                         % (r["card"], r["pin"], stamp, r["pin"][:10], r.get("checks", ""), r.get("note", ""),
                            ", and MANIFEST matches its bytes" if "manifest" in r.get("checks", "") else ""))
                added += 1
        skipped = [r["card"] for r in res if r["verdict"] == "cleared" and r["card"] in have]
        print("CLEARANCE_WRITTEN rows=%d skipped_existing=%d" % (added, len(skipped)))
        for c in skipped:
            # An existing row is never rewritten, so a stale one would be skipped for ever: name every skip.
            print("CLEARANCE_SKIPPED %s (a CLEARANCE row already exists; not rewritten)" % c)

    if "--json" in argv:
        print(json.dumps(res, indent=1))
        return 0

    cleared = [r for r in res if r["verdict"] == "cleared"]
    for r in res:
        tail = r.get("reason") or ("checks=%s%s" % (r.get("checks", ""), r.get("note", "")) if r.get("checks") else r["pin"][:10])
        print("%-14s %-56s %s" % (r["verdict"], r["card"][:56], tail))
        for d in r["detail"][:2]:
            print("               %s" % d[:150])
    tally = {}
    for r in res:
        tally[r["reason"] or "cleared"] = tally.get(r["reason"] or "cleared", 0) + 1
    print("CLEARANCE_DERIVED cards=%d cleared=%d not_cleared=%d %s"
          % (len(res), len(cleared), len(res) - len(cleared),
             " ".join("%s=%d" % (k, tally[k]) for k in sorted(tally))))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
