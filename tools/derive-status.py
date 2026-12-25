#!/usr/bin/env python3
"""Derive a card's status from its return record, and say where the ledger disagrees with it.

Why a script: on 2026-12-25 croupier measured 557 rows and found 106 with no closing record at all and 392 whose
`returns/<card>/` directory still sits on main - the work was done, the result was written, and the DISPATCH status cell
never moved. A status cell that is not derived from the return record is a sentence, and a sentence cannot be checked.
So the cell is computed: a row whose card has a return record takes its status from that record, a row whose card has
none says `no-return-record`, and a cell that disagrees with the record is counted as a contradiction - which is the
number that matters, because it is the count of places the ledger disagrees with itself.

The return record is read at origin/main, and every file in `returns/<card>/` is read up to a byte cap. The verdict words
are the ones the labs actually print: `red`/`FAIL`, `green`/`PASS`, `rc=0`, and `land`/`landed`/`landing`.

Usage:
  python3 tools/derive-status.py                 # every DISPATCH row
  python3 tools/derive-status.py --json
  python3 tools/derive-status.py --card <name>
"""
import csv
import json
import os
import re
import subprocess
import sys

CAP = 4000  # bytes read per return file; a verdict word is never four thousand bytes in

# The cell's own vocabulary, in the desk's words. A row that says it is still waiting and has a return record is the
# contradiction this tool exists to count.
WAITING = ("ready", "placed", "cut", "dispatched", "open", "awaiting")
CLOSED = ("closed", "landed", "dropped", "withdrawn", "superseded", "retired", "returned", "blocked", "accepted")


def sh(*args):
    return subprocess.run(args, capture_output=True, text=True)


def return_dirs():
    out = sh("git", "ls-tree", "-r", "--name-only", "origin/main", "returns/").stdout
    dirs = {}
    for p in out.split("\n"):
        if not p.startswith("returns/"):
            continue
        parts = p.split("/")
        if len(parts) >= 3:
            dirs.setdefault(parts[1], []).append(p)
    return dirs


def read_at(ref, path):
    r = subprocess.run(["git", "show", "%s:%s" % (ref, path)], capture_output=True)
    return r.stdout[:CAP].decode("utf-8", "replace") if r.returncode == 0 else ""


# The vocabulary the returns actually use, in the order that settles a verdict fastest: a stated verdict, a result line,
# a run receipt, and the desk's Turkish forms. Measured 2026-12-25 over 495 return directories: ALL_CHECKS_PASS in 103,
# VERDICT in 39, RESULT in 28, a bare ACCEPT/REFUSE in 1, and 353 directories carry no summary marker at all - which is a
# fact about the returns, not about this reader.
SUMMARY = re.compile(r"(?im)^\s*(?:[-*]\s*)?(verdict|result|outcome|receipt|sonu[c\u00e7]|karar)\s*[:=]\s*(.+)$")
RUNRECEIPT = re.compile(r"(?m)^\s*(ALL_CHECKS_PASS\s+n=\d+|RECEIPT\s+\S+.*)$")


def summary_verdict(blob):
    """The verdict the return states about itself, read from its own summary line rather than by counting words.

    A keyword sweep cannot tell a return that says "red on the base, green on the patch" from one that failed: both
    carry both words. The record's own summary line can, so it is read first and the sweep is only the fallback.
    """
    lines = blob.split("\n")
    m_run = RUNRECEIPT.search(blob)
    for line in lines:
        m = SUMMARY.match(line)
        if not m:
            continue
        word = m.group(2).strip().lower()
        if re.search(r"\b(red|fail|refus|reject)", word):
            return "red"
        if re.search(r"\b(green|pass|ok\b|accept)", word):
            return "green"
        if re.search(r"\b(land|merged|in the tree)", word):
            return "landed"
    if m_run:
        # A run receipt states what the run did: a pass count with no failure is green, a failure count that is not zero
        # is red, and anything else is left to the sweep.
        line = m_run.group(1).lower()
        if re.search(r"fail=0\b", line) or "all_checks_pass" in line:
            return "green"
        if re.search(r"fail=[1-9]", line):
            return "red"
    return ""


def derive_from_record(files):
    """What the return record itself says: landed, green, red, or a record with no verdict word in it."""
    blob = "\n".join(read_at("origin/main", f) for f in files)
    stated = summary_verdict(blob)
    if stated:
        return stated, {"files": len(files), "bytes": len(blob), "from": "summary-line"}
    low = blob.lower()
    landed = bool(re.search(r"\b(landed|landing commit|in the tree)\b", low))
    red = bool(re.search(r"\bred\b|\bfail(ed|ure)?\b|rc=1", low))
    green = bool(re.search(r"\bgreen\b|\bpass(ed)?\b|rc=0", low))
    if landed:
        return "landed", {"red": red, "green": green, "files": len(files), "bytes": len(blob)}
    if red and not green:
        return "red", {"red": red, "green": green, "files": len(files), "bytes": len(blob)}
    if green and not red:
        return "green", {"red": red, "green": green, "files": len(files), "bytes": len(blob)}
    if red and green:
        return "mixed", {"red": red, "green": green, "files": len(files), "bytes": len(blob)}
    return "record-with-no-verdict-word", {"red": red, "green": green, "files": len(files), "bytes": len(blob)}


def cell_class(cell):
    c = cell.strip().lower()
    if not c:
        return "empty"
    first = re.split(r"[\s,.;:-]+", c)[0]
    for w in CLOSED:
        if c.startswith(w) or first == w:
            return "closed-ish"
    for w in WAITING:
        if c.startswith(w) or first == w:
            return "waiting-ish"
    return "other"


def main(argv):
    rows = list(csv.reader(open("docs/DISPATCH.tsv", encoding="utf-8"), delimiter="\t"))
    h = rows[0]
    si, li = h.index("status"), h.index("lab")
    dirs = return_dirs()
    only = argv[argv.index("--card") + 1] if "--card" in argv else None

    out = []
    for r in rows[1:]:
        if not r or len(r) <= si:
            continue
        card = r[0].strip()
        if only and card != only:
            continue
        cell = r[si]
        cls = cell_class(cell)
        files = dirs.get(card, [])
        if not files:
            out.append({"card": card, "lab": r[li], "derived": "no-return-record", "cell_class": cls,
                        "from": "", "gap": "", "contradiction": "", "files": 0})
            continue
        verdict, meta = derive_from_record(files)
        # A gap and a contradiction are two different jobs. An empty cell beside a return record is a gap: the record
        # was never carried across, and it is filled from the record. A cell that says the card is still waiting while
        # the record states a verdict is a contradiction: the two records disagree, and one of them is wrong.
        gap = contradiction = ""
        if cls == "empty":
            gap = "cell is empty, the return record states %s" % verdict
        elif cls == "waiting-ish":
            contradiction = "cell says waiting, the return record states %s" % verdict
        out.append({"card": card, "lab": r[li], "derived": verdict, "cell_class": cls, "from": meta.get("from", ""),
                    "gap": gap, "contradiction": contradiction, "files": meta["files"]})

    if "--json" in argv:
        print(json.dumps(out, indent=1))
        return 0

    derived = [o for o in out if o["derived"] != "no-return-record"]
    norec = [o for o in out if o["derived"] == "no-return-record"]
    gaps = [o for o in out if o["gap"]]
    contra = [o for o in out if o["contradiction"]]
    print("rows=%d with_return_record=%d no_return_record=%d gaps=%d contradictions=%d (gaps+contradictions=%d)"
          % (len(out), len(derived), len(norec), len(gaps), len(contra), len(gaps) + len(contra)))
    tally = {}
    for o in derived:
        tally[o["derived"]] = tally.get(o["derived"], 0) + 1
    print("derived_from_returns " + " ".join("%s=%d" % (k, tally[k]) for k in sorted(tally)))
    print("cell_class " + " ".join("%s=%d" % (k, v) for k, v in
                                   sorted({c: len([o for o in out if o["cell_class"] == c]) for c in
                                           {o["cell_class"] for o in out}}.items())))
    mixed = [o for o in derived if o["derived"] == "mixed"]
    print("mixed_after_summary_line=%d from_summary_line=%d" % (len(mixed), len([o for o in derived if o.get("from")])))
    for o in contra[:40]:
        print("CONTRADICTION %-56s %s" % (o["card"][:56], o["contradiction"][:110]))
    for o in gaps[:10]:
        print("GAP %-64s %s" % (o["card"][:64], o["gap"][:90]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
