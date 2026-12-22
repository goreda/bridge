"""The acceptance test as it is written today: it checks that the build tree is a
subset of the delivery tree and never that the references resolve inside the
build tree. This is the test the card is about.
"""
import case


def run():
    ok = set(case.BUILD) <= set(case.DELIVERY)   # ASSERTS
    if not ok:
        print("FAIL build files are not a subset of the delivery tree")
        return 1
    print("PASS build files are a subset of the delivery tree (build=%s)" % ",".join(case.BUILD))
    print("RECEIPT trees=2 failures=0")
    return 0


if __name__ == "__main__":
    raise SystemExit(run())
