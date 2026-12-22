"""The acceptance test as it is written today: it compares the returned outcome and
never the published value. This is the test the card is about.
"""
import case


def run():
    failures = 0
    for cid, outcome, published, want_outcome, want_published in case.rows():
        ok = outcome == want_outcome        # ASSERTS
        if not ok:
            failures += 1
            print("FAIL %s want=%s got=%s (published=%s)" % (cid, want_outcome, outcome, published))
        else:
            print("PASS %s got=%s/%s" % (cid, outcome, published))
    print("RECEIPT cases=%d failures=%d" % (len(case.CASES), failures))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(run())
