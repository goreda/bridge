"""The acceptance test as it is written today: it compares the verdict and never
the rule that produced it. This is the test the card is about.
"""
import case


def run():
    failures = 0
    for cid, got, rule, want, want_rule in case.rows():
        if got != want:                     # ASSERTS
            failures += 1
            print("FAIL %s want=%s got=%s rule=%s" % (cid, want, got, rule))
        else:
            print("PASS %s got=%s rule=%s" % (cid, got, rule))
    print("RECEIPT cases=%d failures=%d" % (len(case.CASES), failures))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(run())
