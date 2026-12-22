"""A synthetic chapter publish path: a seek is issued, a commit is proven, then the
chapter observation is published. With CASE_MUTANT=publish-on-seek the publish
happens right after the seek, before the commit proof. This is the case, not the
product tree.
"""
import os

COMMITTED = "committed"
NOT_COMMITTED = "not-committed"
MUTANT = os.environ.get("CASE_MUTANT", "")


def navigate_chapter(seek_result, fenced, torn_down):
    published = None
    if MUTANT == "publish-on-seek":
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


def rows():
    for cid, facts, want_outcome, want_published in CASES:
        outcome, published = navigate_chapter(*facts)
        yield cid, outcome, published, want_outcome, want_published


if __name__ == "__main__":
    import sys
    if "--dump" in sys.argv:
        for cid, outcome, published, want_outcome, want_published in rows():
            print("%s outcome=%s published=%s" % (cid, outcome, published))
    else:
        print("this file is the mechanism, not a test; run files/weak.py or run.sh")
