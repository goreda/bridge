"""The acceptance test as it is written today: it asks whether a property has a
publish site at all and never how many. This is the test the card is about.
"""
import case


def run():
    failures = 0
    for name, count, want in case.rows():
        ok = count >= 1                     # ASSERTS
        if not ok:
            failures += 1
            print("FAIL %s has no publish site" % name)
        else:
            print("PASS %s has a publish site (%d)" % (name, count))
    print("RECEIPT properties=%d failures=%d" % (len(case.SURFACE), failures))
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(run())
