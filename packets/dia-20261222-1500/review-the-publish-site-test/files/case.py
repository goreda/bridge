"""A synthetic observation surface and its publish sites: each property must have
exactly one product publish site and one witness check. The defect the card asks
about is a property that gains a second publish site (or loses its only one)
without any test going red. This is the case, not the product tree.
"""
SURFACE = ("chapter", "sid", "aid", "speed", "pause")


def sites(surface=SURFACE, extra=None):
    """One publish site per property; extra adds a second site for a property."""
    table = {name: ["Sources/PLACEHOLDER.swift:1"] for name in surface}
    if extra:
        table[extra] = table[extra] + ["Sources/PLACEHOLDER.swift:2"]
    return table

CHECKS = ("chapter", "sid", "aid", "speed", "pause")

def run(extra=None):
    table = sites(extra=extra)
    failures = 0
    for name in SURFACE:
        ok = len(table.get(name, [])) >= 1
        if not ok:
            failures += 1
            print("FAIL %s has no publish site" % name)
        else:
            print("PASS %s has a publish site (%d)" % (name, len(table[name])))
    print("RECEIPT properties=%d failures=%d" % (len(SURFACE), failures))
    return 0 if failures == 0 else 1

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
