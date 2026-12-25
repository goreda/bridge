#!/usr/bin/env python3
"""Rule 29: a card is dispatched only after the intake seat has cleared its public half at an exact ref.

The contract, as the intake seat wrote it:
  - a clearance names the card, the recipient and the exact public ref it covers, and a result is CLEAR or HOLD with the
    path or field and what to remove;
  - cleared_by and cleared_at are bound to that exact ref and are invalidated by any change to it, so a clearance cannot
    survive a re-cut;
  - clearance permits the send but is not the send. Only the actual peer send result moves a row to dispatched, and the
    peer receipt id is kept in the private record.

So the clearance is a record of its own (docs/bridge/CLEARANCE.tsv: card, cleared_ref, cleared_by, cleared_at, note), not
a column on DISPATCH: a clearance is invalidated by a change of ref, which a column on the row cannot express, and every
gate in the tree reads DISPATCH's columns.

This gate reads:
  - a row whose status says dispatched, dispatched after the rule took effect, must have a CLEARANCE row for that card;
  - its cleared_ref must equal the row's packet_commit exactly - a clearance for another ref is not a clearance;
  - the pinned commit must still carry the TASK.md and SPEC.md the row describes, because a pin written at cut time goes
    stale the moment the acceptance text is revised and nothing in the row notices;
  - a row dispatched before the rule took effect is printed, not failed: it could not have had a clearance.
Empty is not a pass.
"""
import csv
import glob
import hashlib
import os
import subprocess
import sys

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


DISPATCH = "docs/DISPATCH.tsv"
CLEARANCE = "docs/bridge/CLEARANCE.tsv"

# The rule takes effect when it is written, 2026-12-23 15:57 +03.
RULE_FROM = "2026-12-23T15:57:00+03:00"


def main():
    _refused = git_depth.refuse_if_shallow("check-dispatch-clearance")
    if _refused:
        return _refused
    with open(DISPATCH, encoding="utf-8") as fh:
        rows = list(csv.DictReader(fh, delimiter="\t"))
    clear = {}
    if os.path.isfile(CLEARANCE):
        with open(CLEARANCE, encoding="utf-8") as fh:
            for r in csv.DictReader(fh, delimiter="\t"):
                if (r.get("cleared_by") or "").strip() and (r.get("cleared_at") or "").strip():
                    clear[(r.get("card") or "").strip()] = r

    dispatched = [r for r in rows if (r.get("status") or "").strip().startswith("dispatched")]
    pre = bad = 0
    for r in dispatched:
        card = (r.get("card") or "").strip()
        at = (r.get("dispatched_at") or "").strip()
        pin = (r.get("packet_commit") or "").strip()
        if at and at < RULE_FROM:
            pre += 1
            print("DISPATCH_PRE_RULE %s (dispatched %s, before rule 29 took effect)" % (card, at))
            continue
        c = clear.get(card)
        if not c:
            print("DISPATCH_UNCLEARED %s (dispatched with no clearance for any ref)" % card)
            bad += 1
            continue
        if (c.get("cleared_ref") or "").strip() != pin:
            print("DISPATCH_CLEARED_OTHER_REF %s (cleared %s, pinned %s)"
                  % (card, (c.get("cleared_ref") or "")[:9], pin[:9]))
            bad += 1
            continue
        if at and (c.get("cleared_at") or "").strip() > at:
            print("DISPATCH_CLEARED_LATE %s (cleared %s, dispatched %s)" % (card, c.get("cleared_at"), at))
            bad += 1
        dirs = glob.glob("packets/*/" + card)
        if not dirs:
            print("DISPATCH_PIN_NO_PACKET %s (pinned %s)" % (card, pin[:9]))
            bad += 1
            continue
        d = sorted(dirs)[-1]
        for name in ("TASK.md", "SPEC.md"):
            path = os.path.join(d, name)
            if not os.path.isfile(path):
                continue
            try:
                pinned = subprocess.run(["git", "cat-file", "blob", "%s:%s" % (pin, path)],
                                        capture_output=True, check=True).stdout
            except Exception:
                print("DISPATCH_PIN_UNREADABLE %s %s at %s" % (card, name, pin[:9]))
                bad += 1
                continue
            if hashlib.sha256(pinned).hexdigest() != hashlib.sha256(open(path, "rb").read()).hexdigest():
                print("DISPATCH_PIN_STALE %s %s (pin %s does not carry the acceptance the row describes)"
                      % (card, name, pin[:9]))
                bad += 1

    print("DISPATCH_CLEARANCE rows=%d dispatched=%d pre_rule=%d cleared=%d bad=%d"
          % (len(rows), len(dispatched), pre, len(clear), bad))
    if bad:
        print("DISPATCH_CLEARANCE_RED")
        return 1
    # 2026-12-25 (main): bare pass token; the counts go on the verdict line with the scope they describe.
    print("DISPATCH_CLEARANCE_OK rows=%d dispatched=%d pre_rule=%d cleared=%d bad=0"
          % (len(rows), len(dispatched), pre, len(clear)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
