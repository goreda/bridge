#!/usr/bin/env python3
"""Measure a capture of the wireframe-measurement question: one verdict, and the evidence that decided it."""
import sys

NAMES = ['verdict-names-one-side', 'the-expected-value-was-not-moved', 'the-measured-value-keeps-its-digits',
         'the-run-is-named', 'the-family-count-is-carried', 'a-case-that-fails-today-is-named']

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
    out[NAMES[0]] = (f.get("verdict") in VERDICTS, f"verdict={f.get('verdict')}")
    # The refusal that matters: a capture that moved the expected value or widened the tolerance to make the
    # test pass has answered a different question.
    out[NAMES[1]] = (f.get("expected") == "0.65" and f.get("tolerance") == "1e-09",
                     f"expected={f.get('expected')} tolerance={f.get('tolerance')}")
    out[NAMES[2]] = (f.get("measured") == "0.8374999999999999", f"measured={f.get('measured')}")
    out[NAMES[3]] = (bool(f.get("run")) and f.get("run").isdigit(), f"run={f.get('run')}")
    out[NAMES[4]] = (bool(f.get("basis")), f"basis={f.get('basis')} evidence_n={declared} results={len(results)}")
    out[NAMES[5]] = (f.get("case") == "fails-today", f"case={f.get('case')}")
    fails = 0
    for name in NAMES:
        ok, why = out[name]
        print(f"CHECK {name} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
