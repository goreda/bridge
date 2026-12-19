#!/usr/bin/env python3
"""Desk validator for an export plan/encoder reading. Standard library only.

Reads a submission JSON: {"logs":[{"log","plan_codec","opened_codec","receipt_encoders","verdict"}]}
and compares it, as a set, with files/expected/verdicts.tsv. A log is RED when the plan's codec and the codec the
encoder actually opened differ, or when the opened codec is not in the receipt's encoder list. The two readings
stay separate: the plan is what was asked for, the opened encoder is what ran.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))

def expected():
    rows = []
    for i, line in enumerate(open(os.path.join(HERE, "expected", "verdicts.tsv")).read().splitlines()):
        if i and line.strip():
            rows.append(line.split("\t"))
    return {(r[0], r[1], r[2], r[3], r[4]) for r in rows}

def main():
    if len(sys.argv) != 2:
        print("usage: validate.py SUBMISSION.json"); return 2
    try:
        d = json.load(open(sys.argv[1]))
    except Exception as e:
        print("REFUSED submission is not readable JSON: %s" % e); return 1
    got = set()
    for r in d.get("logs", []):
        got.add((r.get("log", ""), r.get("plan_codec", ""), r.get("opened_codec", ""),
                 r.get("receipt_encoders", ""), r.get("verdict", "")))
    exp = expected()
    problems = []
    if got != exp:
        problems.append("verdict set differs: missing=%d extra=%d" % (len(exp - got), len(got - exp)))
        for r in sorted(exp - got)[:3]:
            problems.append("  missing row %s plan=%s opened=%s verdict=%s" % (r[0], r[1], r[2], r[4]))
        for r in sorted(got - exp)[:3]:
            problems.append("  unexpected row %s plan=%s opened=%s verdict=%s" % (r[0], r[1], r[2], r[4]))
    for r in got:
        if r[1] == r[2] and r[4] == "RED":
            problems.append("%s is RED while plan and opened agree: the reason has to be named" % r[0])
        if r[1] != r[2] and r[4] == "GREEN":
            problems.append("%s is GREEN while plan and opened differ" % r[0])
    if problems:
        print("REFUSED %d problem(s)" % len(problems))
        for p in problems:
            print("  " + p)
        return 1
    print("ACCEPTED logs=%d" % len(got))
    return 0

if __name__ == "__main__":
    sys.exit(main())
