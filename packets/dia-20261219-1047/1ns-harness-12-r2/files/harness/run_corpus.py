"""Every case must land on its expected answer, and its claim column must agree with it.

The claim column is the gate the lab asked for: a row whose label says "no duplicates" must not
expect a drop. A row whose label and data disagree makes the verdict lie, which is worse than a
missing row.
"""
import os
import sys

import rules

HERE = os.path.dirname(os.path.abspath(__file__))
TIMELINES = os.path.join(HERE, "timelines")

passed = 0
failed = 0


def record(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


def claim_agrees(claim, expected):
    """A claim is a shape the expected answer must have. This is what stops a label lying."""
    if claim == "drops-none":
        return "dropped=0" in expected
    if claim == "drops-one":
        return "dropped=1" in expected
    if claim == "drops-n":
        return expected.startswith("dropped=") and "dropped=0" not in expected
    if claim == "identity":
        return expected == rules.IDENTITY
    if claim == "order":
        return expected == "FILE_ORDER" or expected.startswith("DIFFERS")
    if claim == "settings-collapse":
        return expected.startswith("settings_differ=yes") and "dropped_under_triple=1" in expected
    if claim == "settings-no-collapse":
        return expected == "would_drop=0"
    return False


def main():
    rows = [ln.split("\t") for ln in open(os.path.join(HERE, "cases.tsv"), encoding="utf-8").read().split("\n")
            if ln.strip() and not ln.startswith("case\t")]
    for case, rule, timeline, arg, expected, claim, spec in rows:
        p = os.path.join(TIMELINES, timeline)
        text = open(p, encoding="utf-8").read() if timeline != "-" and os.path.isfile(p) else None
        got = rules.RULES[rule](text)
        record("case %s answers %s" % (case, expected), str(got) == expected, "got %r" % (got,))
        record("case %s: the claim %s matches its data" % (case, claim), claim_agrees(claim, expected),
               "claim %s vs expected %r" % (claim, expected))
    record("the runner measured every case", passed + failed == len(rows) * 2,
           "measured %d, named %d" % (passed + failed, len(rows) * 2))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
