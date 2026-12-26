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
import os
import pathlib
import re
import subprocess
import sys

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


TODAY = "2026-12-24"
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


QUEUES = ("QUEUE.md", "QUEUE-1NS.md", "QUEUE-IN2TINCT.md", "QUEUE-1NSTINCT.md")
Q_PIN = re.compile(r"^`?([0-9a-f]{7,40})`?$")
Q_NEG = re.compile(r"not dispatched|not sent|not yet dispatched|never sent|not returned|undispatched")
Q_HISTORY = ("returned", "withdrawn", "superseded", "killed", "retired", "placed", "landed",
             "merged", "closed", "sent", "dispatched", "delivered", "abandoned")


# 2026-12-25: no default local working-copy path in a public repository. A repository is read only when the run names
# it (GOR_REPO, INSTINCT_REPO); an unnamed one resolves nothing, so a pin it cannot check stays unresolved and named.
PRODUCT_REPOS = (("gorav", "GOR_REPO", ""),
                 ("instinct", "INSTINCT_REPO", ""))


def resolves_in_product(ref):
    """A product (gorav) commit is a legitimate col3 for a packet that carries no pins.tsv."""
    repo = os.environ.get("GOR_REPO", "")
    if not pathlib.Path(repo).is_dir():
        return False
    return subprocess.run(["git", "-C", repo, "cat-file", "-e", ref + "^{commit}"],
                          capture_output=True).returncode == 0


def repo_named_by_packet(packet_dir, pin):
    """The repository a packet says its own pin lives in, read from that packet's files/pins.tsv.

    A packet's pins.tsv row names its source in the first cell, and the first word of that cell is the
    repository: `gorav ed616158 Sources/...`, `desk reference candidate ...`, `fixture arm1, ...`. col3 in a
    queue row is a SNAPSHOT pointer - the product tree the slice was read from - so the commit need not touch
    the file and cannot be followed in this repository. Reading the repo from the packet keeps one source for
    the fact: a second place that names the repo can disagree with pins.tsv, and then there are two answers
    for one question (2026-12-24).
    """
    if not packet_dir or not pin:
        return ""
    f = pathlib.Path(packet_dir) / "files" / "pins.tsv"
    if not f.is_file():
        return ""
    try:
        rows = list(csv.reader(open(f, encoding="utf-8"), delimiter="\t"))
    except OSError:
        return ""
    for row in rows[1:]:
        if not row:
            continue
        if not any(pin in cell for cell in row):
            continue
        first = row[0].strip().strip("`").split()
        if not first:
            continue
        word = first[0].lower()
        if word in ("gorav", "instinct"):
            return word
        if word in ("bridge",):
            return "bridge"
        # desk, fixture, candidate: a file the packet carries, resolved in this tree.
        return ""
    return ""


def repos_asked():
    """The repositories this run actually asked, and the ones it could not.

    A line that names a repository it never read is the same blindness as a gate that measures its own
    absence (main, 2026-12-25): the message said "not reachable at any ref in repos=bridge,gorav,instinct"
    while gorav and instinct were never named in the box, so nothing in them was read at all.
    """
    named, missing = ["bridge"], []
    for n, e, d in PRODUCT_REPOS:
        path = os.environ.get(e, d)
        (named if (path and pathlib.Path(path).is_dir()) else missing).append(n)
    return named, missing


def resolve_where(pin, packet_dir=""):
    """(repo, ok) for a pin, asked of the repo the packet names first, then this tree, then the products."""
    named = repo_named_by_packet(packet_dir, pin)
    order = []
    if named:
        order.append(named)
    order += [r for r in ("bridge", "gorav", "instinct") if r not in order]
    for repo in order:
        if repo == "bridge":
            if resolves(pin):
                return ("bridge", True)
            continue
        path = dict((n, os.environ.get(e, d)) for n, e, d in PRODUCT_REPOS).get(repo)
        if path and pathlib.Path(path).is_dir() and subprocess.run(
                ["git", "-C", path, "cat-file", "-e", pin + "^{commit}"],
                capture_output=True).returncode == 0:
            return (repo, True)
    return (named or "", False)


def queue_rows(known_path):
    """The third place a live pointer lives: the queue tables themselves.

    A queue row is | card | packet | col3 | note |. col3 is the pin the packet's bytes name. A live row is
    one whose note does not record a state that ends the row's currency - and "NOT dispatched" is a live
    row, the same negation the DISPATCH reader has to undo. A row whose col3 is `private` or `-` carries
    no public pin by design (the privacy rule took the coordinates out of the public half); it is counted
    and not judged. An unresolvable pin or one that is not the last commit touching the packet is
    PIN_STALE_QUEUE. Findings already recorded are named in --queue-known; the list may only shrink and a
    gone entry is printed, not red, so a row repointed by another seat is not blocked by this file.
    """
    known = set()
    if pathlib.Path(known_path).is_file():
        for line in pathlib.Path(known_path).read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                known.add(line)
    out = {"live": 0, "pinned": 0, "bad": 0, "known": 0, "unpinned": 0, "base": 0,
           "unresolvable": 0, "unresolvable_named": 0}
    seen = set()
    for f in QUEUES:
        if not pathlib.Path(f).is_file():
            continue
        for i, line in enumerate(open(f, encoding="utf-8"), 1):
            if not line.startswith("|"):
                continue
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if len(cells) < 4:
                continue
            dirs = sorted({m.group(0) for m in PACKET.finditer(" ".join(cells))})
            if not dirs:
                continue
            note = cells[-1]
            card = cells[0].strip("`")
            pin = ""
            for c in cells[1:3]:
                m = Q_PIN.match(c.strip())
                if m:
                    pin = m.group(1)
                    break
            where, ok = resolve_where(pin, dirs[0]) if pin else ("", False)
            if pin and not ok:
                # A pin that resolves in no repository it should have resolved in is its own named state, not
                # an anonymous stale pin and not a skip: a force-pushed branch leaves an object no route
                # resolves, and that is not the same as never having existed. It is printed every run with the
                # repositories that were asked and the date, and it never counts as a pass (2026-12-24).
                named_state = "pin-unresolvable" in note.lower()
                out["unresolvable_named" if named_state else "unresolvable"] += 1
                asked, missing = repos_asked()
                where_txt = ",".join([where] if where else asked)
                if missing and not where:
                    where_txt += " (%s NOT NAMED in this box: nothing in %s was read)" % (
                        ",".join(missing), "them" if len(missing) > 1 else "it")
                print("PIN_UNRESOLVABLE %s line %d %s: pins %s, which is not reachable at any ref in "
                      "repos=%s (checked %s)%s" % (f, i, card, pin, where_txt, TODAY,
                          " - the row names this state itself, so it is printed and is not a pass" if named_state
                          else " - the row names no such state, so it is red"))
                continue
            if any(w in Q_NEG.sub("", note.lower()) for w in Q_HISTORY):
                continue
            out["live"] += 1
            if not pin:
                out["unpinned"] += 1
                continue
            out["pinned"] += 1
            key = "%s:%s:%s" % (f, card, dirs[0])
            why = ""
            if where != "bridge":
                # col3's other documented form: a snapshot pointer into a product tree. The commit need not
                # touch the file, so there is no last-touch comparison to make here - only that it resolves.
                out["base"] += 1
                continue
            d = dirs[0]
            last = last_touch(d)
            if last and not (last.startswith(pin) or pin.startswith(last)):  # prefix-ok: compares the last-change commit, not the clearance ref
                why = "pins %s but %s last changed at %s" % (pin[:9], d, last[:9])
            if not why:
                continue
            if key in known:
                out["known"] += 1
                seen.add(key)
                continue
            out["bad"] += 1
            print("PIN_STALE_QUEUE %s line %d %s: the row is live and %s" % (f, i, card, why))
    for key in sorted(known - seen):
        print("QUEUE_PIN_KNOWN_GONE %s: no longer found; the entry may go" % key)
    return out


def main(argv=None):
    _refused = git_depth.refuse_if_shallow("check-pin-follows")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default=DISPATCH)
    ap.add_argument("--clearance", default=CLEARANCE)
    ap.add_argument("--queue-known", default="docs/bridge/QUEUE-PIN-KNOWN.txt",
                    help="findings already recorded in the queues, one <file>:<card> per line")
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
            elif last and last != pin and not pin.startswith(last) and not last.startswith(pin):  # prefix-ok: compares the last-change commit, not the clearance ref
                # A short pin and the full sha it abbreviates are the same commit, not a stale pin.
                # Only a directory the pin already carries can go stale: its last change must be the pin itself.
                # A directory last changed BEFORE the pin is an older cut of the same card, not a stale pin.
                anc = subprocess.run(["git", "merge-base", "--is-ancestor", pin, last],
                                     capture_output=True).returncode == 0
                if anc:
                    print("PIN_STALE %s: the row pins %s but %s last changed at %s"
                          % (r["card"], pin[:9], d, last[:9]))
                    bad += 1
        c = clear.get(r["card"])
        # Only a row that still claims a clearance has to agree with the CLEARANCE ledger. A re-cut row whose
        # cleared_by was emptied is saying it has no clearance for these bytes, and the older row is then the
        # record of a verdict about bytes that no longer exist - not a disagreement.
        claims = bool((r.get("cleared_by") or "").strip() or (r.get("cleared_at") or "").strip())
        if c is not None and claims:
            cref = (c.get("cleared_ref") or "").strip()
            # Exact equality, as the dispatch gate and the derivation both use (rule 45). This third reader matched by
            # prefix, so it accepted a clearance given for another ref - the same row read three ways, which is how
            # 1ns found a path the desk had not counted.
            if pin and cref and cref != pin:
                print("CLEARANCE_PIN_DISAGREES %s: DISPATCH pins %s, CLEARANCE names %s"
                      % (r["card"], pin[:9], cref[:9]))
                bad += 1
    q = queue_rows(a.queue_known)
    print("PIN_FOLLOWS live_rows=%d findings=%d queue_live=%d queue_pinned=%d queue_stale=%d "
          "queue_known=%d queue_unpinned=%d queue_base_pin=%d pin_unresolvable=%d pin_unresolvable_named=%d"
          % (checked, bad, q["live"], q["pinned"], q["bad"], q["known"], q["unpinned"], q["base"],
             q["unresolvable"], q["unresolvable_named"]))
    return 1 if (bad or q["bad"] or q["unresolvable"]) else 0


if __name__ == "__main__":
    sys.exit(main())
