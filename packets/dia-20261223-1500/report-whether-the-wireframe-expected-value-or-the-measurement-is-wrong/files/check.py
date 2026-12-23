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
    out = {}
    for line in lines:
        if not line.startswith("CLAIM "):
            continue
        for tok in line.split()[1:]:
            if "=" in tok:
                key, value = tok.split("=", 1)
                out[key] = value
    return out


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    f = fields(lines)
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    declared = None
    if len(ev) == 1 and ev[0].split()[-1].startswith("n="):
        declared = ev[0].split()[-1][2:]
    results = [t for l in lines if l.startswith("CHECK ") for t in l.split() if t.startswith("result=")]
    out = {}
    # A verdict that names both sides, or neither, has not decided anything.
    # the verdict must name one side AND rest on something: 'basis' is the reasoning claim-fields.txt names
    out[NAMES[0]] = (f.get("verdict") in VERDICTS and bool(f.get("basis")),
                     f"verdict={f.get('verdict')} basis={f.get('basis')}")
    out[NAMES[1]] = (bool(f.get("expected")), f"expected={f.get('expected')}")
    out[NAMES[2]] = (bool(f.get("tolerance")), f"tolerance={f.get('tolerance')}")
    out[NAMES[3]] = (bool(f.get("measured")), f"measured={f.get('measured')}")
    out[NAMES[4]] = (bool(f.get("run")) and f.get("run").replace("-", "").isalnum(), f"run={f.get('run')}")
    out[NAMES[5]] = (f.get("case") == "fails-today", f"case={f.get('case')} evidence_n={declared} results={len(results)}")
    fails = 0
    for name in NAMES:
        ok, why = out[name]
        print(f"CHECK {name} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
