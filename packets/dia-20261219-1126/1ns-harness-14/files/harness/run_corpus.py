"""Every case must land on its expected answer. Codes only, never printed prose."""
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


def main():
    rows = [ln.split("\t") for ln in open(os.path.join(HERE, "cases.tsv"), encoding="utf-8").read().split("\n")
            if ln.strip() and not ln.startswith("case\t")]
    for case, rule, timeline, arg, expected, spec in rows:
        text = open(os.path.join(TIMELINES, timeline), encoding="utf-8").read()
        got = rules.RULES[rule](text, float(arg)) if rule in rules.POINT_RULES else rules.RULES[rule](text, arg)
        record("case %s answers %s" % (case, expected), str(got) == expected, "got %r" % (got,))
    record("every case names a rule the harness implements",
           {r[1] for r in rows} <= set(rules.RULES), str({r[1] for r in rows} - set(rules.RULES)))
    record("every case names a timeline the packet carries",
           {r[2] for r in rows} <= set(os.listdir(TIMELINES)), str({r[2] for r in rows} - set(os.listdir(TIMELINES))))
    record("the runner measured every case", passed + failed == len(rows) + 2,
           "measured %d, named %d" % (passed + failed, len(rows) + 2))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
