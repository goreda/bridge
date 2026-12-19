"""Every case must land on its expected verdict, and on its expected rule code when it refuses.

The runner asserts on values and codes, never on printed prose, and checks its own count: the closing
line prints only when the number of checks it measured equals the number the corpus names.
"""
import os
import sys

import check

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
    rows = []
    for ln in open(os.path.join(HERE, "cases.tsv"), encoding="utf-8").read().split("\n"):
        if not ln.strip() or ln.startswith("case\t"):
            continue
        rows.append(ln.split("\t"))
    for case, rule, timeline, clock, expected, code, spec in rows:
        text = None
        if timeline != "-":
            p = os.path.join(TIMELINES, timeline)
            if os.path.isfile(p):
                text = open(p, encoding="utf-8").read()
        clock_v = float(clock)
        kind, got = check.ask(rule, text, clock_v)
        if code:
            record("case %s answers %s" % (case, code),
                   kind == "code" and got == code, "got %s %r" % (kind, got))
        else:
            record("case %s answers %s" % (case, expected),
                   kind == "value" and str(got) == expected, "got %s %r" % (kind, got))
    rules_seen = {r[1] for r in rows if r[5] == ""}
    record("every case names a rule the harness implements",
           rules_seen <= set(__import__("rules").RULES), "unknown %s" % sorted(rules_seen - set(__import__("rules").RULES)))
    record("the runner measured every case the corpus names",
           passed + failed == len(rows) + 1, "measured %d, named %d" % (passed + failed, len(rows) + 1))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
