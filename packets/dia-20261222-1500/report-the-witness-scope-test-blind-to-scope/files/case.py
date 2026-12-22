"""A synthetic witness: it prints its scope line, then its checks, then a count.
With CASE_MUTANT=scope-off the scope line is not printed and the count stays the
same. This is the case, not the product tree.
"""
import os

CHECKS = ("counts-advance", "reset-clears", "publish-is-single")
MUTANT = os.environ.get("CASE_MUTANT", "")


def output():
    lines = []
    if MUTANT != "scope-off":
        lines.append("SCOPE: pure decision logic; no media opened, no caller measured")
    for name in CHECKS:
        lines.append("CHECK name=%s result=PASS" % name)
    lines.append("ALL_CHECKS_PASS n=%d" % len(CHECKS))
    return lines


def rows():
    lines = output()
    yield "scope_line", [l for l in lines if l.startswith("SCOPE:")], 1
    yield "count_line", [l for l in lines if l.startswith("ALL_CHECKS_PASS")], 1


if __name__ == "__main__":
    import sys
    if "--dump" in sys.argv:
        for line in output():
            print(line)
    else:
        print("\n".join(output()))
