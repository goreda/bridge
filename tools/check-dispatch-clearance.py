#!/usr/bin/env python3
"""Rule 29: a card is dispatched only after the intake seat has cleared its public half, and the row says who and when.

The intake seat caught four leaks on three cards on 2026-12-23 - the wireframe numbers, the wireframe SPEC prose, the
wireframe fixture example, and 0853's SPEC describing the private workflow - and every one of them was caught after the
cut. A review that happens after the lab has been told the card is theirs is a report, not a gate. This makes the review
that already happens a required step with a name and a timestamp on it.

The rule this reads: a row whose status says dispatched must carry cleared_by and cleared_at, cleared_at must not be
later than dispatched_at, and a row with no status word at all is a draft and is not read. Empty is not a pass.
"""
import csv
import glob
import hashlib
import os
import subprocess
import sys

PATH = "docs/DISPATCH.tsv"

# The rule takes effect when it is written, 2026-12-23 15:56 +03. A row dispatched before it cannot have a clearance it
# had no way to obtain, and a gate that turns eight historical rows red forever is a gate everyone learns to read past -
# the same defect as a baseline of known defects. Those rows are counted and printed, never silently passed.
RULE_FROM = "2026-12-23T15:56:00+03:00"


def main():
    with open(PATH, encoding="utf-8") as fh:
        rows = list(csv.DictReader(fh, delimiter="\t"))
    dispatched = [r for r in rows if (r.get("status") or "").strip().startswith("dispatched")]
    bad = 0
    pre = 0
    for r in dispatched:
        who = (r.get("cleared_by") or "").strip()
        when = (r.get("cleared_at") or "").strip()
        card = r.get("card", "?")
        at0 = (r.get("dispatched_at") or "").strip()
        if at0 and at0 < RULE_FROM:
            pre += 1
            print("DISPATCH_PRE_RULE %s (dispatched %s, before rule 29 took effect)" % (card, at0))
            continue
        if not who or not when:
            print("DISPATCH_UNCLEARED %s (dispatched with cleared_by=%r cleared_at=%r)" % (card, who, when))
            bad += 1
            continue
        at = (r.get("dispatched_at") or "").strip()
        if at and when > at:
            print("DISPATCH_CLEARED_LATE %s (cleared %s, dispatched %s)" % (card, when, at))
            bad += 1
    # A cleared card also has a pin that still carries the acceptance the row describes: a commit written at cut time goes
    # stale the moment the acceptance text is revised, and nothing in the row notices.
    for r in dispatched:
        if (r.get("status") or "").strip().startswith("dispatched") is False:
            continue
        card = (r.get("card") or "").strip()
        pin = (r.get("packet_commit") or "").strip()
        at0 = (r.get("dispatched_at") or "").strip()
        if not card or not pin or (at0 and at0 < RULE_FROM):
            continue
        dirs = glob.glob("packets/*/" + card)
        if not dirs:
            print("DISPATCH_PIN_NO_PACKET %s (pinned %s)" % (card, pin[:9]))
            bad += 1
            continue
        d = sorted(dirs)[-1]
        for name in ("TASK.md", "SPEC.md"):
            path = os.path.join(d, name)
            try:
                pinned = subprocess.run(["git", "cat-file", "blob", "%s:%s" % (pin, path)],
                                        capture_output=True, check=True).stdout
                head = open(path, "rb").read()
            except Exception:
                print("DISPATCH_PIN_UNREADABLE %s %s at %s" % (card, name, pin[:9]))
                bad += 1
                continue
            if hashlib.sha256(pinned).hexdigest() != hashlib.sha256(head).hexdigest():
                print("DISPATCH_PIN_STALE %s %s (pin %s does not carry the acceptance the row describes)"
                      % (card, name, pin[:9]))
                bad += 1
    print("DISPATCH_CLEARANCE rows=%d dispatched=%d pre_rule=%d bad=%d" % (len(rows), len(dispatched), pre, bad))
    if bad:
        print("DISPATCH_CLEARANCE_RED")
        return 1
    print("DISPATCH_CLEARANCE_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
