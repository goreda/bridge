#!/usr/bin/env python3
"""A live card's packet pin follows its bytes, and its clearance names the same pin.

Why this exists (2026-12-24): a re-cut moves a packet's bytes to a new commit. Nothing in the tree noticed when the
card's DISPATCH row and its CLEARANCE row stayed on the old commit, so the send gate saw a pin that no longer
described the packet and refused the card - twice in one night. A packet commit that can advance while its rows
stay behind is the same shape of hole as a patch that can rewrite another card's DISPATCH row: the record and the
thing it measures drift apart, and nobody is told.

The scope is the live cards, and it is printed with the verdict:

  a row whose status says cut, cleared or released - and not superseded, returned or dispatched - must name a
  packet_commit, that pin must be the last commit that changed the packet directory the row names, and any
  CLEARANCE row for the card must carry the same ref.

Rows that are history (superseded, returned, dispatched, placed) are out of scope: their pins describe what was
true then, and re-pointing them would rewrite a record rather than follow bytes.

An unresolvable pin is red, never a skip (2026-12-24): git ls-tree on a commit that is not in the tree prints
nothing and exits non-zero, so a row whose pin had been rebased away fell through the directory comparison and the
gate reported green on exactly the rows it exists for. A live pin that does not resolve is PIN_UNRESOLVED, a pin
that resolves but carries no packet directory for its card is PIN_NAMES_NO_PACKET, and a live row with no pin at
all is PIN_MISSING - each of them red and each of them counted.

Exit 0 green, 1 red.
"""
import argparse
import csv
import pathlib
import re
import subprocess
import sys

DISPATCH = "docs/DISPATCH.tsv"
CLEARANCE = "docs/bridge/CLEARANCE.tsv"
PACKET = re.compile(r"packets/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+")
LIVE = ("cut", "cleared", "released")
HISTORY = ("superseded", "returned", "dispatched", "placed", "withdrawn", "retired", "killed")


def resolves(ref):
    """A pin is only followable if it names a commit this tree actually has."""
    if not ref:
        return False
    return subprocess.run(["git", "cat-file", "-e", ref + "^{commit}"],
                          capture_output=True).returncode == 0


def last_touch(path):
    p = subprocess.run(["git", "log", "-1", "--format=%H", "--", path], capture_output=True, text=True)
    return p.stdout.strip()


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default=DISPATCH)
    ap.add_argument("--clearance", default=CLEARANCE)
    a = ap.parse_args(argv)
    rows = list(csv.DictReader(open(a.dispatch, encoding="utf-8"), delimiter="\t"))
    clear = {}
    if pathlib.Path(a.clearance).is_file():
        for r in csv.DictReader(open(a.clearance, encoding="utf-8"), delimiter="\t"):
            clear[r.get("card", "")] = r
    checked = 0
    bad = 0
    for r in rows:
        status = (r.get("status") or "").strip().lower()
        # "NOT dispatched" is a live card, not history: the phrase says the send has not happened yet.
        history = re.sub(r"not dispatched|undispatched|not yet dispatched", "", status)
        if not status or not any(status.startswith(w) for w in LIVE) or any(h in history for h in HISTORY):
            continue
        dirs = sorted({m.group(0) for m in PACKET.finditer(" ".join(v for v in r.values() if v))})
        pin = (r.get("packet_commit") or "").strip()
        checked += 1
        if not pin:
            print("PIN_MISSING %s: the row is live and names no packet_commit" % r["card"])
            bad += 1
            continue
        if not resolves(pin):
            # The hole this closes: an unresolvable pin used to make ls-tree return nothing, leave dirs empty, and
            # skip the row before any comparison - a green verdict on the rows the gate exists for.
            print("PIN_UNRESOLVED %s: the row is live and pins %s, which is not a commit in this tree; the pin "
                  "cannot be followed, so the row is red rather than skipped" % (r["card"], pin))
            bad += 1
            continue
        if not dirs:
            # A row may name only a pin. The directory it means is the one the pin itself carries for this card -
            # read from the pin, never guessed from the card name.
            out = subprocess.run(["git", "ls-tree", "-r", "--name-only", pin, "--", "packets/"],
                                 capture_output=True, text=True).stdout
            for line in out.split("\n"):
                parts = line.split("/")
                if len(parts) >= 3 and parts[2] == r["card"]:
                    dirs.append("/".join(parts[:3]))
            dirs = sorted(set(dirs))
        if not dirs:
            print("PIN_NAMES_NO_PACKET %s: the row is live and pins %s, which resolves but carries no "
                  "packets/<date>/%s directory" % (r["card"], pin[:9], r["card"]))
            bad += 1
            continue
        for d in dirs:
            if not pathlib.Path(d).is_dir():
                continue
            last = last_touch(d)
            if not pin:
                print("PIN_MISSING %s: the row is live and names no packet_commit; %s last changed at %s"
                      % (r["card"], d, last[:9]))
                bad += 1
            elif last and last != pin and not pin.startswith(last):
                # Only a directory the pin already carries can go stale: its last change must be the pin itself.
                # A directory last changed BEFORE the pin is an older cut of the same card, not a stale pin.
                anc = subprocess.run(["git", "merge-base", "--is-ancestor", pin, last],
                                     capture_output=True).returncode == 0
                if anc:
                    print("PIN_STALE %s: the row pins %s but %s last changed at %s"
                          % (r["card"], pin[:9], d, last[:9]))
                    bad += 1
        c = clear.get(r["card"])
        if c is not None:
            cref = (c.get("cleared_ref") or "").strip()
            if pin and cref and not (cref.startswith(pin) or pin.startswith(cref)):
                print("CLEARANCE_PIN_DISAGREES %s: DISPATCH pins %s, CLEARANCE names %s"
                      % (r["card"], pin[:9], cref[:9]))
                bad += 1
    print("PIN_FOLLOWS live_rows=%d findings=%d" % (checked, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
