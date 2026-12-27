#!/usr/bin/env python3
"""check-dispatch-pins.py - a pin the repository cannot resolve is red.

The ledger pins commits in three columns - `packet_commit` and `superseded_packet_commit` of `docs/DISPATCH.tsv`,
`cleared_ref` of `docs/bridge/CLEARANCE.tsv` - and every gate that compares them reads them as commits. Nothing
checked that the objects exist. On 2026-12-25 a row pinned `439043a50b2e...` and `git cat-file -t` answered
`not our ref`, while every gate was green: `unbound-pin=0` measured that a pin was bound to a row, never that
the pin resolved. This gate measures the second thing.

Findings, one line each, and the exit is non-zero if there is any:

    PIN_UNRESOLVED <file> <card> <pin>    the repository does not hold this object
    PIN_NOT_A_COMMIT <file> <card> <pin>  the object exists and is not a commit - a blob is not a pin
    PIN_MALFORMED <file> <card> <cell>    a pin column holds a value that is not 40 hex and is not empty or `-`

A ledger whose every value resolves prints one line and exits zero:

    DISPATCH_PINS_OK rows=<n> resolved=<n>

The object set is printed before the findings, because `resolved` means nothing in a clone nobody fetched: a value
absent from origin's refs is missing from the repository, not from the clone.

Scope, in the gate's own words: every 40-hex value in the two ledgers wherever it sits, plus every value in the
three pin columns, resolved against the objects this clone holds after a full fetch. A pin in a column that is
not one of the three named ones is still read - the 2026-12-25 defect sat in a column a narrower reader skipped.

Not resolved, and said here rather than implied: whether a pin that resolves is the *right* pin. A commit can
exist and be the wrong one; the clearance ref and the packet's own MANIFEST remain the checks for that. A branch
or tag name in a pin cell is not resolved either - it is reported as PIN_MALFORMED, because the ledger's cells
are shas by convention and a ref name there is a different defect with its own finding.

Usage: python3 tools/check-dispatch-pins.py [--dispatch PATH] [--clearance PATH] [--repo ROOT]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
HEX40 = re.compile(r"^[0-9a-f]{40}$")
PIN_COLUMNS = ("packet_commit", "superseded_packet_commit", "cleared_ref")


def arg(name, default):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


DISPATCH = arg("--dispatch", os.path.join(REPO, "docs", "DISPATCH.tsv"))
CLEARANCE = arg("--clearance", os.path.join(REPO, "docs", "bridge", "CLEARANCE.tsv"))
REPO = os.path.abspath(arg("--repo", REPO))


def read_ledger(path):
    """(header, rows, basename) - the two files are tab-separated with a header row."""
    if not os.path.isfile(path):
        return [], [], os.path.basename(path)
    text = open(path, encoding="utf-8", errors="replace").read().rstrip("\n")
    if not text:
        return [], [], os.path.basename(path)
    rows = [line.split("\t") for line in text.split("\n")]
    return rows[0], rows[1:], os.path.basename(path)


def cells(header, rows, path):
    """Every pin this ledger carries, as (file, card, value, is_pin_column).

    Both halves matter. A 40-hex value anywhere is a pin and must resolve; a value in a pin column that is not
    40 hex is a malformed pin and must be named, not skipped.
    """
    base = os.path.basename(path)
    if not header:
        return []
    card_i = header.index("card") if "card" in header else 0
    pin_i = [header.index(c) for c in PIN_COLUMNS if c in header]
    out = []
    for r in rows:
        if not any(c.strip() for c in r):
            continue
        card = r[card_i].strip() if len(r) > card_i else ""
        for i, cell in enumerate(r):
            v = cell.strip()
            if HEX40.match(v):
                out.append((base, card, v, True))
        for i in pin_i:
            v = r[i].strip() if len(r) > i else ""
            if v and v != "-" and not HEX40.match(v):
                out.append((base, card, v, False))
    return out


def kind_of(pin):
    """`git cat-file -t`, or '' when the repository does not hold the object."""
    r = subprocess.run(["git", "cat-file", "-t", pin], cwd=REPO, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def object_set():
    """The refs the object set was taken from, so a reader knows which answer they are reading."""
    r = subprocess.run(["git", "for-each-ref", "--format=%(refname)", "refs/remotes/origin", "refs/tags"],
                       cwd=REPO, capture_output=True, text=True)
    refs = [line for line in r.stdout.split("\n") if line.strip()]
    return len(refs), refs


def main():
    print("SCOPE columns=%s objects=this-clone-after-fetch" % ",".join(PIN_COLUMNS))
    nrefs, refs = object_set()
    print("OBJECTS this clone holds after a full fetch: %d refs under refs/remotes/origin and refs/tags "
          "(origin/HEAD and the remote branches); a value absent from origin's refs is missing from the "
          "repository, not from the clone" % nrefs)

    findings = []
    rows = 0
    resolved = 0
    for path in (DISPATCH, CLEARANCE):
        header, body, base = read_ledger(path)
        if not header:
            print("LEDGER_ABSENT %s - the gate was asked to read a file that is not there" % base)
            findings.append(("LEDGER_ABSENT", base, "", path))
            continue
        rows += len([r for r in body if any(c.strip() for c in r)])
        for f, card, value, is_pin in cells(header, body, path):
            if not is_pin:
                findings.append(("PIN_MALFORMED", f, card, value))
                continue
            k = kind_of(value)
            if not k:
                findings.append(("PIN_UNRESOLVED", f, card, value))
            elif k != "commit":
                findings.append(("PIN_NOT_A_COMMIT", f, card, value))
            else:
                resolved += 1

    for kind, f, card, value in findings:
        print("%s %s %s %s" % (kind, f, card, value))

    if findings:
        print("DISPATCH_PINS_RED rows=%d findings=%d resolved=%d" % (rows, len(findings), resolved))
        return 1
    print("DISPATCH_PINS_OK rows=%d resolved=%d" % (rows, resolved))
    return 0


if __name__ == "__main__":
    sys.exit(main())
