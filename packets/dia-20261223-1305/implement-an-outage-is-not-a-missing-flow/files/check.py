#!/usr/bin/env python3
"""Measure a capture of the outage-answer card: one answer per cause, not one per route."""
import sys

NAMES = ['outage-answer-differs-from-the-configuration', 'outage-names-the-authority',
         'the-configuration-answer-is-unchanged', 'the-outage-carries-a-retry-flag',
         'a-fault-is-not-a-configuration', 'the-three-routes-answer-alike']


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


def routes(lines):
    got = []
    for line in lines:
        if not line.startswith("ROUTE "):
            continue
        d = dict(t.split("=", 1) for t in line.split()[1:] if "=" in t)
        got.append((d.get("name"), d.get("answer")))
    return got


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    f = fields(lines)
    r = routes(lines)
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    declared = None
    if len(ev) == 1 and ev[0].split()[-1].startswith("n="):
        declared = ev[0].split()[-1][2:]
    results = [t for l in lines if l.startswith("CHECK ") for t in l.split() if t.startswith("result=")]
    out = {}
    out[NAMES[0]] = (bool(f.get("outage-error")) and bool(f.get("config-error")) and f.get("outage-error") != f.get("config-error"),
                     f"outage-error={f.get('outage-error')} config-error={f.get('config-error')}")
    out[NAMES[1]] = (f.get("outage-cause") == "authority", f"outage-cause={f.get('outage-cause')}")
    out[NAMES[2]] = (f.get("config-status") == "503" and f.get("config-error") == "email-flow-unavailable" and f.get("config-retry") == "absent",
                     f"config-status={f.get('config-status')} config-error={f.get('config-error')} config-retry={f.get('config-retry')}")
    out[NAMES[3]] = (f.get("outage-status") == "503" and f.get("outage-retry") == "true",
                     f"outage-status={f.get('outage-status')} outage-retry={f.get('outage-retry')}")
    out[NAMES[4]] = (f.get("fault-status") == "500" and f.get("fault-error") != f.get("config-error"),
                     f"fault-status={f.get('fault-status')} fault-error={f.get('fault-error')}")
    names = sorted(n for n, _ in r)
    answers = sorted({a for _, a in r})
    out[NAMES[5]] = (names == ["consume", "login", "register"] and len(answers) == 1,
                     f"routes={names} answers={answers} evidence_n={declared} results={len(results)}")
    fails = 0
    for name in NAMES:
        ok, why = out[name]
        print(f"CHECK {name} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
