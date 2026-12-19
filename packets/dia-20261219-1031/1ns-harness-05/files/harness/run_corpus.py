"""Regression harness: every rule in the corpus must fire at least once.

A corpus that stops exercising a rule is a corpus that stopped testing it, and a green run over it
would say nothing about that rule. This harness reads the same cases the corpus runs and fails when
a rule, a refusal code or a verdict disappears from them.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CASES = os.path.join(HERE, "cases.tsv")

REQUIRED_RULES = ["cue_active", "cue_gap", "cue_overlap", "clock_jump"]
REQUIRED_CODES = ["TIMELINE_MISSING", "RULE_UNKNOWN", "CLOCK_NOT_A_TIME"]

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


def main():
    rows = []
    for ln in open(CASES, encoding="utf-8").read().split("\n"):
        if not ln.strip() or ln.startswith("case\t"):
            continue
        rows.append(ln.split("\t"))
    rules = [r[1] for r in rows]
    codes = [r[5] for r in rows if r[5]]
    values = [r for r in rows if not r[5]]
    for rule in REQUIRED_RULES:
        record("rule %s fires in the corpus" % rule, rule in rules, "0 cases")
    for code in REQUIRED_CODES:
        record("refusal %s fires in the corpus" % code, code in codes, "0 cases")
    record("the corpus carries both verdict kinds", bool(values) and bool(codes),
           "%d value, %d code" % (len(values), len(codes)))
    record("no rule is exercised by a single case only",
           all(rules.count(r) >= 2 for r in REQUIRED_RULES),
           str({r: rules.count(r) for r in REQUIRED_RULES}))
    record("the coverage harness measured every requirement",
           passed + failed == len(REQUIRED_RULES) + len(REQUIRED_CODES) + 2,
           "measured %d" % (passed + failed))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
