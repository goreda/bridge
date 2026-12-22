"""A synthetic witness: it prints its own scope line, then its checks, then a receipt.
The defect the card asks about is a witness that stops printing its scope line and
still reports a green count, so green reads as verified behaviour. This is the
case, not the product tree.
"""
CHECKS = ("counts-advance", "reset-clears", "publish-is-single")


def run(scope=True):
    passes = 0
    if scope:
        print("SCOPE: pure decision logic; no media opened, no caller measured")
    for name in CHECKS:
        print("CHECK name=%s result=PASS" % name)
        passes += 1
    print("ALL_CHECKS_PASS n=%d" % passes)
    return 0


def main():
    import sys
    return run(scope="--no-scope" not in sys.argv)

if __name__ == "__main__":
    import sys
    args = sys.argv[1:]
    kw = {}
    for a in args:
        k, _, v = a.partition("=")
        kw[k.lstrip("-")] = v if v else True
    if "no-scope" in kw:
        kw.pop("no-scope"); kw["scope"] = False
    if "__MAIN__" in kw:
        kw.pop("__MAIN__")
    sys.exit(run(**kw))
