#!/usr/bin/env python3
"""Measure the shape of a return for this card: one verdict, and the fields that carry the evidence.

This checker measures the SHAPE of a return and never the two numbers: those are in the private assignment, and a
public packet that carried them would publish the tree it is about. The desk compares the numbers the return
states with the assignment's.
"""
import sys

NAMES = ['verdict-names-one-side', 'the-expected-value-is-carried', 'the-tolerance-is-carried',
         'the-measured-value-is-carried', 'the-run-is-named', 'a-case-that-fails-today-is-named']

VERDICTS = ("expected-value-wrong", "measured-path-wrong")


def fields(lines):
    """One dict per CLAIM line, in order. A capture may carry more than one example, and every one of them is a
    claim: merging them into one dict lets a second example overwrite the first, so an example could be reversed and
    the checker would never see it."""
    out = []
    for line in lines:
        if not line.startswith("CLAIM "):
            continue
        f = {}
        for tok in line.split()[1:]:
            if "=" in tok:
                key, value = tok.split("=", 1)
                f[key] = value
        out.append(f)
    return out


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    claims = fields(lines) or [{}]
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    declared = None
    if len(ev) == 1 and ev[0].split()[-1].startswith("n="):
        declared = ev[0].split()[-1][2:]
    results = [t for l in lines if l.startswith("CHECK ") for t in l.split() if t.startswith("result=")]
    out = {}
    # A verdict that names both sides, or neither, has not decided anything.
    # the verdict must name one side AND rest on something: 'basis' is the reasoning claim-fields.txt names
    def every(fn):
        return all(fn(f) for f in claims)

    out[NAMES[0]] = (every(lambda f: f.get("verdict") in VERDICTS and bool(f.get("basis"))),
                     "verdicts=" + ",".join(str(f.get("verdict")) for f in claims))
    out[NAMES[1]] = (every(lambda f: bool(f.get("expected"))),
                     "expected=" + ",".join(str(f.get("expected")) for f in claims))
    out[NAMES[2]] = (every(lambda f: bool(f.get("tolerance"))),
                     "tolerance=" + ",".join(str(f.get("tolerance")) for f in claims))
    out[NAMES[3]] = (every(lambda f: bool(f.get("measured"))),
                     "measured=" + ",".join(str(f.get("measured")) for f in claims))
    out[NAMES[4]] = (every(lambda f: bool(f.get("run")) and f.get("run").replace("-", "").isalnum()),
                     "run=" + ",".join(str(f.get("run")) for f in claims))
    out[NAMES[5]] = (every(lambda f: f.get("case") == "fails-today"),
                     "case=" + ",".join(str(f.get("case")) for f in claims)
                     + f" evidence_n={declared} results={len(results)}")
    fails = 0
    for name in NAMES:
        ok, why = out[name]
        print(f"CHECK {name} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
