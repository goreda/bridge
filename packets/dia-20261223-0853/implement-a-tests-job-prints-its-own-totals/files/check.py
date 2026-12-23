#!/usr/bin/env python3
"""Measure one run's log for the totals line this card asks for.

Three questions, each answered on its own so an arm turns one check red alone. The third has two shapes: when per-suite lines
exist the counters must agree with them; when none exist the counters must read zero and the log must carry a path marker, so a
run that silently did nothing cannot pass as a path that legitimately ran nothing.

Which markers count as path markers is not decided here: they are read from a markers file, one pattern per line, which the
private assignment supplies for the workflow it names. The sample list shipped beside this file exists so the wrapper can
measure itself; it is not the workflow's list.

Usage: check.py <log> [--markers FILE]
"""
import re
import sys

NAMES = ("executed", "passed", "failed")


def load_markers(argv):
    if "--markers" in argv:
        i = argv.index("--markers")
        path = argv[i + 1]
        del argv[i:i + 2]
    else:
        path = "files/markers.sample.txt"
    patterns = []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            patterns.append(re.compile(r"^" + line + r"\b"))
    return patterns


def measure(path, patterns):
    lines = open(path, encoding="utf-8").read().splitlines()
    totals = [l for l in lines if l.startswith("TOTALS ")]
    suites = [l for l in lines if l.startswith("SUITE ")]
    markers = [l for l in lines if any(m.search(l) for m in patterns)]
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
              and int(pairs["failed"]) == s_failed)
        out["totals-agree-or-read-zero-with-a-path-marker"] = (ok, "totals vs suites")
        return out

    zero = all(int(pairs[n]) == 0 for n in NAMES)
    out["totals-agree-or-read-zero-with-a-path-marker"] = (zero and bool(markers), "zero=%s marker=%s" % (zero, bool(markers)))
    return out


def main(argv):
    patterns = load_markers(argv)
    path = argv[0]
    result = measure(path, patterns)
    bad = 0
    for name, (ok, why) in result.items():
        print("%s %s %s" % (name, "PASS" if ok else "FAIL", why))
        bad += 0 if ok else 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
