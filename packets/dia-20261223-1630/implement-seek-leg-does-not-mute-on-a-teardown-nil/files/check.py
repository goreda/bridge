#!/usr/bin/env python3
"""Measure the shape of a return for this card: two cases, each with its own outcome, and the run that measured it.

This checker measures SHAPE and never the product's behaviour: what the leg does is the return's claim, and the desk reads
it against the private assignment. Every CLAIM line is a claim; a second example may not overwrite the first.
"""
import sys

NAMES = ['the-two-cases-are-distinguished', 'the-expected-outcome-is-carried',
         'the-measured-outcome-is-carried', 'the-run-is-named']

CASES = ("teardown-nil-in-flight", "genuine-timeout")
VERDICTS = ("teardown-nil-lands", "genuine-timeout-times-out")


def fields(lines):
    out = []
    for line in lines:
        if not line.startswith("CLAIM "):
            continue
        f = {}
        for tok in line.split()[1:]:
            if "=" in tok:
                k, v = tok.split("=", 1)
                f[k] = v
        out.append(f)
    return out


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    claims = fields(lines) or [{}]
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    declared = ev[0].split()[-1][2:] if len(ev) == 1 and ev[0].split()[-1].startswith("n=") else None
    out = {}
    out[NAMES[0]] = (len(claims) >= 2 and {c.get("case") for c in claims} == set(CASES)
                     and all(c.get("verdict") in VERDICTS and bool(c.get("basis")) for c in claims),
                     "cases=" + ",".join(str(c.get("case")) for c in claims)
                     + " verdicts=" + ",".join(str(c.get("verdict")) for c in claims))
    out[NAMES[1]] = (all(bool(c.get("expected")) for c in claims),
                     "expected=" + ",".join(str(c.get("expected")) for c in claims))
    out[NAMES[2]] = (all(bool(c.get("measured")) for c in claims),
                     "measured=" + ",".join(str(c.get("measured")) for c in claims))
    out[NAMES[3]] = (all(bool(c.get("run")) and c.get("run").replace("-", "").isalnum() for c in claims),
                     "run=" + ",".join(str(c.get("run")) for c in claims) + f" evidence_n={declared}")
    fails = 0
    for name in NAMES:
        ok, why = out[name]
        print(f"CHECK {name} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
