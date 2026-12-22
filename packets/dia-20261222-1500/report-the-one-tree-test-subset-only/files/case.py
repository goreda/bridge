"""A synthetic two-tree fixture: the delivery tree carries one file the build tree
does not. With CASE_MUTANT=dangling a compiled file references that delivery-only
file, so the build breaks while both trees are unchanged. This is the case, not
the product tree.
"""
import os

DELIVERY = ("Alpha.swift", "Beta.swift", "Gamma.swift")
BUILD = ("Alpha.swift", "Beta.swift")
MUTANT = os.environ.get("CASE_MUTANT", "")


def references():
    table = {"Alpha.swift": ["Beta.swift"], "Beta.swift": []}
    if MUTANT == "dangling":
        table["Alpha.swift"] = ["Beta.swift", "Gamma.swift"]
    return table


def build_passes():
    for source in BUILD:
        for target in references().get(source, []):
            if target not in BUILD:
                return (False, "missing %s referenced by %s" % (target, source))
    return (True, "ok")


def rows():
    ok, reason = build_passes()
    yield "build", ok, reason, True


if __name__ == "__main__":
    import sys
    if "--dump" in sys.argv:
        ok, reason = build_passes()
        print("build_passes=%s reason=%s" % (ok, reason))
        print("subset=%s" % (set(BUILD) <= set(DELIVERY)))
    else:
        ok, reason = build_passes()
        print("build_passes=%s reason=%s" % (ok, reason))
