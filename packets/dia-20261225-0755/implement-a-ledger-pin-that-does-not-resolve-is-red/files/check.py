#!/usr/bin/env python3
"""The witness for implement-a-ledger-pin-that-does-not-resolve-is-red.

It measures the resolution rule on three shipped fixture ledgers, scans the live ledger, and then measures the gate the
card asks for: that it exists, and that it refuses a ledger carrying a pin this repository cannot resolve.

Usage: python3 files/check.py [--repo ROOT]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PKT = os.path.dirname(HERE)
REPO = os.path.abspath(os.path.join(PKT, "..", "..", ".."))
if "--repo" in sys.argv:
    REPO = sys.argv[sys.argv.index("--repo") + 1]
GATE = os.path.join(REPO, "tools", "check-dispatch-pins.py")
HEX40 = re.compile(r"^[0-9a-f]{40}$")
checks = []


def check(name, ok, detail=""):
    checks.append((name, bool(ok), detail))


PIN_COLUMNS = ("packet_commit", "superseded_packet_commit", "cleared_ref")


def pins_of(dispatch, clearance):
    """Every 40-hex value the two files carry, wherever it sits, plus a non-hex value in a pin column.

    The second half is the lesson of 2026-12-25: 439043a50b2e sat in a column that is not the named pin column, and a
    reader that scanned only `packet_commit` reported the ledger clean. A cell that is present, is in a pin column and is
    not 40 hex is a finding too - a malformed pin is the same defect in a different shape.
    """
    out = []
    for path in (dispatch, clearance):
        if not os.path.isfile(path):
            continue
        rows = [l.split("\t") for l in open(path, encoding="utf-8").read().rstrip("\n").split("\n")]
        head = rows[0]
        card_i = head.index("card") if "card" in head else 0
        pin_cols = [head.index(c) for c in PIN_COLUMNS if c in head]
        for r in rows[1:]:
            card = r[card_i].strip() if len(r) > card_i else ""
            for cell in r:
                v = cell.strip()
                if HEX40.match(v):
                    out.append((os.path.basename(path), card, v))
            for i in pin_cols:
                v = r[i].strip() if len(r) > i else ""
                if v and not HEX40.match(v) and v not in ("-",):
                    out.append((os.path.basename(path), card, v))
    return out


def kind_of(pin):
    r = subprocess.run(["git", "cat-file", "-t", pin], cwd=REPO, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def findings(dispatch, clearance):
    """The rule the gate must implement: a value that is not 40 hex is malformed; a value that does not resolve to a
    commit is unresolved. A blob resolves and is still not a pin."""
    bad = []
    for f, card, pin in pins_of(dispatch, clearance):
        if not HEX40.match(pin):
            bad.append(("PIN_MALFORMED", f, card, pin))
            continue
        k = kind_of(pin)
        if k != "commit":
            bad.append(("PIN_UNRESOLVED" if not k else "PIN_NOT_A_COMMIT", f, card, pin))
    return bad


def main():
    fx = os.path.join(HERE, "fixtures")
    clean = findings(os.path.join(fx, "clean", "dispatch.tsv"), os.path.join(fx, "clean", "clearance.tsv"))
    check("a-ledger-whose-pins-resolve-is-green", not clean, "findings=%d" % len(clean))

    dang = findings(os.path.join(fx, "dangling", "dispatch.tsv"), os.path.join(fx, "dangling", "clearance.tsv"))
    named = [b for b in dang if b[0] == "PIN_UNRESOLVED" and b[3] == "439043a50b2ec158034c753066bd387bf1575be1"]
    check("a-dangling-pin-is-found-and-names-its-row", len(dang) == 1 and bool(named),
          "findings=%s" % ",".join("%s:%s" % (b[0], b[2]) for b in dang))

    blob = findings(os.path.join(fx, "blobpin", "dispatch.tsv"), os.path.join(fx, "blobpin", "clearance.tsv"))
    check("a-pin-that-resolves-to-a-blob-is-refused",
          len(blob) == 1 and blob[0][0] == "PIN_NOT_A_COMMIT", "findings=%s" % ",".join(b[0] for b in blob))

    live_d = os.path.join(REPO, "docs", "DISPATCH.tsv")
    live_c = os.path.join(REPO, "docs", "bridge", "CLEARANCE.tsv")
    live = findings(live_d, live_c)
    rows = len(pins_of(live_d, live_c))
    un = sum(1 for b in live if b[0] == "PIN_UNRESOLVED")
    mal = sum(1 for b in live if b[0] == "PIN_MALFORMED")
    print("SCOPE columns=packet_commit,superseded_packet_commit,cleared_ref objects=this-clone-after-fetch")
    check("the-live-ledger-is-scanned", rows > 0,
          "pins=%d unresolved=%d malformed=%d %s" % (rows, un, mal, " ".join(b[2] for b in live[:4])))

    check("the-gate-exists-at-tools/check-dispatch-pins.py", os.path.isfile(GATE), "path=%s" % GATE)

    if os.path.isfile(GATE):
        r = subprocess.run([sys.executable, GATE, "--dispatch", os.path.join(fx, "dangling", "dispatch.tsv"),
                            "--clearance", os.path.join(fx, "dangling", "clearance.tsv")],
                           capture_output=True, text=True, cwd=REPO)
        out = r.stdout + r.stderr
        named = "implement-mail-family-guards-the-other-three-reads" in out
        scope = "objects" in out.lower()
        check("the-gate-refuses-a-dangling-pin-and-names-its-object-set", r.returncode != 0 and named and scope,
              "rc=%d named_row=%s object_set=%s" % (r.returncode, "yes" if named else "no", "yes" if scope else "no"))
    else:
        check("the-gate-refuses-a-dangling-pin-and-names-its-object-set", False, "no gate to run: tools/check-dispatch-pins.py is absent")

    for name, ok, detail in checks:
        print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
    fails = sum(1 for _, ok, _ in checks if not ok)
    print("RECEIPT implement-a-ledger-pin-that-does-not-resolve-is-red checks=%d fail=%d" % (len(checks), fails))
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
