"""The acceptance test as it is written today: it reads the green count and the
exit code and never the scope line. This is the test the card is about.
"""
import case


def run():
    lines = case.output()
    count = None
    for line in lines:
        if line.startswith("ALL_CHECKS_PASS"):
            count = int(line.rsplit("=", 1)[1])
    ok = count == len(case.CHECKS)          # ASSERTS
    if not ok:
        print("FAIL count=%s want=%d" % (count, len(case.CHECKS)))
        return 1
    print("PASS count=%d" % count)
    print("RECEIPT checks=%d failures=0" % count)
    return 0


if __name__ == "__main__":
    raise SystemExit(run())
