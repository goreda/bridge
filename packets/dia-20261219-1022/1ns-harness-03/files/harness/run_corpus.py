"""Run the corpus: every case must land on its verdict, and on its code when it is refused.

The runner asserts on codes, never on printed prose, and it checks its own count: the closing line
is printed only when the number of checks it measured equals the number the corpus names.
"""
import os
import sys

import check

HERE = os.path.dirname(os.path.abspath(__file__))
CASES = os.path.join(HERE, "cases")
FIXTURES = os.path.join(HERE, "fixtures")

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
    for ln in open(os.path.join(CASES, "cases.tsv"), encoding="utf-8").read().split("\n"):
        if not ln.strip() or ln.startswith("case\t"):
            continue
        name, manifest, verdict, code = ln.split("\t")
        rows.append((name, manifest, verdict, code))
    for name, manifest, verdict, code in rows:
        got = check.check(os.path.join(CASES, manifest), FIXTURES)
        if verdict == "accept":
            record("case %s is accepted" % name, got == [], "got %s" % (got,))
        else:
            record("case %s is refused with %s" % (name, code), code in got, "got %s" % (got,))
    named = {code for _, _, verdict, code in rows if verdict == "refuse"}
    unknown = sorted(named - check.CODES)
    record("every case names a code the checker can emit", unknown == [], "unknown %s" % (unknown,))
    both = [c for c in check.check(os.path.join(CASES, "wrong-number.tsv"), FIXTURES)
            if c in ("VALUE_EXPECTED_BUT_REFUSED", "REFUSAL_EXPECTED_BUT_VALUE")]
    record("a wrong number is a mismatch, not a refusal", both == [], "got %s" % (both,))
    record("the runner measured every case the corpus names", passed + failed == len(rows) + 2,
           "measured %d, named %d" % (passed + failed, len(rows) + 2))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
