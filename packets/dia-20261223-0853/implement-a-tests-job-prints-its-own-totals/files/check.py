#!/usr/bin/env python3
"""Measure one run's log for the totals line this card asks for.

Three questions, each answered on its own so an arm turns one check red alone. The third one has two shapes, because a run that
stands down executes nothing and therefore has no per-suite lines to agree with: either the numbers agree with the per-suite
lines in the same log, or the run says in its own words that it stood down and executed nothing. Silence satisfies neither.
"""
import re
import sys

NAMES = ("executed", "passed", "failed")
STANDDOWN = re.compile(r"^STANDDOWN\b")


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    totals = [l for l in lines if l.startswith("TOTALS ")]
    suites = [l for l in lines if l.startswith("SUITE ")]
    standdown = [l for l in lines if STANDDOWN.search(l)]
    out = {}

    out["a-totals-line-is-printed"] = (len(totals) == 1, "TOTALS lines=%d" % len(totals))
    if len(totals) != 1:
        out["three-counters-are-named-once-each"] = (True, "no totals line to read")
        out["totals-agree-or-the-run-says-it-stood-down"] = (True, "no totals line to read")
        return out

    body = totals[0]
    pairs = dict(re.findall(r"\b([a-z]+)=(\d+)\b", body))
    named = [n for n in NAMES if n in pairs]
    once = all(len(re.findall(r"\b%s=" % n, body)) == 1 for n in NAMES)
    out["three-counters-are-named-once-each"] = (len(named) == 3 and once, "named=%d once=%s" % (len(named), once))
    if not (len(named) == 3 and once):
        out["totals-agree-or-the-run-says-it-stood-down"] = (True, "no named counters to compare")
        return out

    if suites:
        s_total = sum(int(m) for m in re.findall(r"\btotal=(\d+)", " ".join(suites)))
        s_failed = sum(int(m) for m in re.findall(r"\bfailed=(\d+)", " ".join(suites)))
        ok = (int(pairs["executed"]) == s_total
              and int(pairs["failed"]) == s_failed
              and int(pairs["passed"]) + int(pairs["failed"]) == int(pairs["executed"]))
        out["totals-agree-or-the-run-says-it-stood-down"] = (
            ok, "executed=%s suites=%d failed=%s suite_failed=%d" % (pairs["executed"], s_total, pairs["failed"], s_failed))
        return out

    # no per-suite lines: this is only a pass when the run stood down and says so, and executed nothing
    if not standdown:
        out["totals-agree-or-the-run-says-it-stood-down"] = (
            False, "no per-suite lines and no stand-down marker: a run that did nothing cannot pass as a stand-down")
        return out
    if int(pairs["executed"]) != 0:
        out["totals-agree-or-the-run-says-it-stood-down"] = (
            False, "no per-suite lines but executed=%s: a stand-down executes nothing" % pairs["executed"])
        return out
    out["totals-agree-or-the-run-says-it-stood-down"] = (True, "stood down, executed=0, marker present")
    return out


def main(argv):
    path = argv[0] if argv else "files/fixtures/log-shape.txt"
    result = measure(path)
    bad = 0
    for name, (ok, why) in result.items():
        print("%s %s %s" % (name, "PASS" if ok else "FAIL", why))
        bad += 0 if ok else 1
    print("CHECKS n=%d fail=%d" % (len(result), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
