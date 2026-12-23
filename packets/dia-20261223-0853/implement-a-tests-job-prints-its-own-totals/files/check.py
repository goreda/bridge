#!/usr/bin/env python3
"""Measure one run's log for the totals line this card asks for.

Three questions, each answered on its own so an arm turns one check red alone. The third has two shapes: when per-suite lines
exist the counters must agree with them; when none exist the counters must read zero and the log must carry the path's own
marker, so a run that silently did nothing cannot pass as a path that legitimately ran nothing.
"""
import re
import sys

NAMES = ("executed", "passed", "failed")
PATH_MARKERS = (re.compile(r"^STAND_DOWN\b"), re.compile(r"^PROVIDER_MISSING\b"), re.compile(r"^BUILD_FAIL\b"))


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    totals = [l for l in lines if l.startswith("TOTALS ")]
    suites = [l for l in lines if l.startswith("SUITE ")]
    markers = [l for l in lines if any(m.search(l) for m in PATH_MARKERS)]
    out = {}

    out["exactly-one-totals-line"] = (len(totals) == 1, "TOTALS lines=%d" % len(totals))
    if len(totals) != 1:
        out["three-counters-are-named-once-each"] = (True, "no totals line to read")
        out["totals-agree-or-read-zero-with-a-path-marker"] = (True, "no totals line to read")
        return out

    body = totals[0]
    pairs = dict(re.findall(r"\b([a-z]+)=(\d+)\b", body))
    named = [n for n in NAMES if n in pairs]
    once = all(len(re.findall(r"\b%s=" % n, body)) == 1 for n in NAMES)
    out["three-counters-are-named-once-each"] = (len(named) == 3 and once, "named=%d once=%s" % (len(named), once))
    if not (len(named) == 3 and once):
        out["totals-agree-or-read-zero-with-a-path-marker"] = (True, "no named counters to compare")
        return out

    if suites:
        s_total = sum(int(m) for m in re.findall(r"\btotal=(\d+)", " ".join(suites)))
        s_failed = sum(int(m) for m in re.findall(r"\bfailed=(\d+)", " ".join(suites)))
        ok = (int(pairs["executed"]) == s_total
              and int(pairs["failed"]) == s_failed
              and int(pairs["passed"]) + int(pairs["failed"]) == int(pairs["executed"]))
        out["totals-agree-or-read-zero-with-a-path-marker"] = (
            ok, "executed=%s suites=%d failed=%s suite_failed=%d" % (pairs["executed"], s_total, pairs["failed"], s_failed))
        return out

    if not markers:
        out["totals-agree-or-read-zero-with-a-path-marker"] = (
            False, "no per-suite lines and no path marker: a run that did nothing cannot pass as a path that ran nothing")
        return out
    if any(int(pairs[n]) != 0 for n in NAMES):
        out["totals-agree-or-read-zero-with-a-path-marker"] = (
            False, "no per-suite lines but executed=%s passed=%s failed=%s: a path that ran nothing counts zero"
            % (pairs["executed"], pairs["passed"], pairs["failed"]))
        return out
    out["totals-agree-or-read-zero-with-a-path-marker"] = (True, "path marker present, counters zero")
    return out


def main(argv):
    path = argv[0] if argv else "files/fixtures/log-tests.txt"
    result = measure(path)
    bad = 0
    for name, (ok, why) in result.items():
        print("%s %s %s" % (name, "PASS" if ok else "FAIL", why))
        bad += 0 if ok else 1
    print("CHECKS n=%d fail=%d" % (len(result), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
