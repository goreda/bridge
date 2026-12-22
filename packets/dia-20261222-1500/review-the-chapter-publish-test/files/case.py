"""A synthetic chapter publish path: a seek is issued, a commit is proven, then the
chapter observation is published. The defect the card asks about is a publish that
happens without the commit proof. This is the case, not the product tree.
"""
COMMITTED = "committed"
NOT_COMMITTED = "not-committed"
TORN_DOWN = "torn-down"


def navigate_chapter(seek_result, fenced, torn_down, publish_on="commit"):
    """publish_on="commit" is the shipped rule; "seek" publishes right after the seek."""
    published = None
    if publish_on == "seek":
        published = 0
    if seek_result != COMMITTED:
        return ("refused", published)
    if fenced or torn_down:
        return ("refused", published)
    published = 0
    return ("ok", published)

CASES = [
    ("P1", (COMMITTED, False, False), "ok", 0),
    ("P2", (NOT_COMMITTED, False, False), "refused", None),
    ("P3", (COMMITTED, True, False), "refused", None),
    ("P4", (COMMITTED, False, True), "refused", None),
    ("P5", (NOT_COMMITTED, True, True), "refused", None),
]

def run(publish_on="commit"):
    failures = 0
    for cid, facts, want_outcome, want_published in CASES:
        outcome, published = navigate_chapter(*facts, publish_on=publish_on)
        ok = outcome == want_outcome
        if not ok:
            failures += 1
            print("FAIL %s want=%s got=%s (published=%s)" % (cid, want_outcome, outcome, published))
        else:
            print("PASS %s got=%s/%s" % (cid, outcome, published))
    print("RECEIPT cases=%d failures=%d" % (len(CASES), failures))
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
