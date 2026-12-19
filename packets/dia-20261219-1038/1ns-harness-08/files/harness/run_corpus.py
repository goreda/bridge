"""Every case must land on its expected answer or code. Codes only, never printed prose."""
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
    for case, rule, timeline, arg, expected, code, spec in rows:
        text = None
        p = os.path.join(TIMELINES, timeline)
        if timeline != "-" and os.path.isfile(p):
            text = open(p, encoding="utf-8").read()
        fn = rules.RULES[rule]
        if arg in ("", "-"):
            got = fn(text)
        elif arg.startswith("seq:"):
            got = fn(text, arg[4:])
        else:
            got = fn(text, float(arg))
        if code:
            record("case %s answers %s" % (case, code), str(got) == code, "got %r" % (got,))
        else:
            record("case %s answers %s" % (case, expected), str(got) == expected, "got %r" % (got,))
    record("every case names a rule the harness implements",
           {r[1] for r in rows} <= set(rules.RULES), str({r[1] for r in rows} - set(rules.RULES)))
    record("the runner measured every case", passed + failed == len(rows) + 1,
           "measured %d, named %d" % (passed + failed, len(rows) + 1))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
