#!/usr/bin/env python3
"""Rule 45: a clearance is a ledger record, not an authority, and it does not travel with a ref change.

(Until 2026-12-26 this line cited "Rule 29", and DESK-RULES 29 is a rule about patches - a citation that pointed at
the wrong rule, which is why nobody could rely on it. The rule it describes is now rule 45, in one place.)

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
import re
import glob
import hashlib
import os
import subprocess
import sys
import clearance_state as cs  # noqa: E402  (tools/ is the script directory)
import gate_line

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


STALE = []


def stale_ref_rows():
    """Rows that say cleared while no clearance exists at their pin and no human row granted one at the re-cut.

    This is the control behind rule 45: the label may not outlive the ref it was given for. A row that carries it
    anyway is named, and the run is red - a rule with no control is a statement of intent.
    """
    import csv as _csv
    rows = list(_csv.DictReader(open(CLEARANCE, encoding="utf-8"), delimiter="\t"))
    at_pin = set()
    for r in rows:
        card = (r.get("card") or "").strip()
        ref = (r.get("cleared_ref") or "").strip().lower()
        if not card:
            continue
        # One shape for a ref, shared with every other tool that reads this field: a 7-to-40-hex prefix is a
        # different claim from the full ref, and this branch held its own idea of the shape (1ns, 2026-12-26).
        if cs.shape_ok(ref):
            at_pin.add((card, ref))
    out = []
    for n, r in enumerate(_csv.DictReader(open(DISPATCH, encoding="utf-8"), delimiter="\t"), 2):
        if (r.get("clearance") or "").strip() != "cleared":
            continue
        card = (r.get("card") or "").strip()
        pin = (r.get("packet_commit") or "").strip().lower()
        # Exact, like the dispatched branch below it (rule 45). This control matched by prefix for one hour, which
        # made the same file hold two rules for the same field - the shape 1ns caught by reading the file rather than
        # the list of files. The card-level re-grant skip that used to sit above this line made a row unjudged as soon
        # as its card carried any re-grant note, whatever ref that note named (main, 2026-12-26 22:28): a re-grant is
        # a clearance only when the record carries the effective dispatch row's own ref by name.
        if any(c == card and ref == pin for c, ref in at_pin if pin):
            continue
        out.append((n, card, pin))
    return out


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

    # Rule 45's control: a label may not outlive the ref it was given for.
    stale = stale_ref_rows()
    for n, card, pin in stale:
        print("CLEARANCE_STALE_REF %s line=%d: the cell says cleared, no clearance exists at its pin %s, and no "
              "human row granted one at the re-cut" % (card, n, (pin or '-')[:9]))
    bad += len(stale)
    print("DISPATCH_CLEARANCE rows=%d dispatched=%d pre_rule=%d cleared=%d stale_ref=%d bad=%d"
          % (len(rows), len(dispatched), pre, len(clear), len(stale), bad))
    if bad:
        print("DISPATCH_CLEARANCE_RED")
        return 1
    # 2026-12-25 (main): bare pass token; the counts go on the verdict line with the scope they describe.
    print(gate_line.ok("DISPATCH_CLEARANCE", len(rows), dispatched=len(dispatched), pre_rule=pre,
                       cleared=len(clear), bad=0) if rows
          else gate_line.nothing("DISPATCH_CLEARANCE", "no dispatch rows in scope"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
