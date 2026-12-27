#!/usr/bin/env python3
"""Rule 208: a return that carries bytes carries the tree and the integrator at the moment it returns.

A card comes back with a patch and its row does not say which tree the patch belongs to or who
will integrate it. Nothing downstream can route it and nothing fails: the row sits, the card
ages, and four days later it is a backlog with no owner. On 2026-12-23 that was 112 rows, 111
of them older than 24 hours and the oldest 105 hours.

The rule binds returns that carry bytes. A return that carries words and no artifact is not a
return an integrator can act on - measured on 2026-12-23, not one of those 112 held a patch, a
diff or a file - so such a row leaves the `returned` family and says `words-only <reason>`. It
is counted and printed by this check, and it is not routed, because routing words is how a
queue earns a reputation for being full of nothing.

Rows already in the ledger when the rule landed are recorded by name in
docs/bridge/RETURN-ROUTE-GRANDFATHERED.tsv. That file is not a baseline: a baseline hides,
because the count goes into a file, the check goes green and nobody reads the number again.
This one is printed on every run and may only shrink. A grandfathered row that has since been
routed, or that is no longer in the ledger at all, is a stale entry and the check is red until
somebody removes it. So the printed number is the number of cards still unrouted, and it cannot
drift away from the truth in either direction.

Exit 0 green, 1 red.
"""
import argparse
import pathlib
import datetime
import re
import subprocess
import sys

def _commit():
    """The commit this count was read at, printed beside it.

    Rule 12 says a number travels with what counted it; a rule that says it and a line that prints it are different
    things, and only one of them catches the message that quotes a count from a tree it did not measure (main,
    2026-12-23 11:54).
    """
    try:
        out = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
        return out.stdout.strip() or "unknown"
    except Exception:
        return "unknown"


STATUS, CARD, WHEN = "status", "card", "dispatched_at"
ROUTE = ("target_tree", "integrator")
# 2026-12-27 (main): not every card owes a landing. A card whose acceptance sentence is "the desk runs run.sh" has the
# desk for a counterpart, not a lane: its integrator cell is EMPTY on purpose and empty is not a defect. The same holds
# for a card the desk cannot measure here and for one that is a measurement with nothing to land. Those rows are printed
# as DESK_RUN_NO_INTEGRATOR and are not counted as missing routing.
NO_LANDING = ("unmeasurable-here", "nothing-to-land", "unjudgeable", "pending-measurement", "stale-pin", "no-ledger")
RETURNED = ("returned", "returned-accepted", "returned-unlanded")
WORDS = "words-only"
# 2026-12-24 (main): `blocked` is a state, not a failure. A card can be returned, unlanded, and waiting on something
# outside the desk's hands - the owner's freeze is the common one - and a red for that blocks every other push and
# hides the difference between our defect and his decision. A blocked row carries a reason from this set and the date
# it became blocked. It is printed by name on every run so it is never invisible, and a block older than BLOCK_DAYS
# turns red, because a block that lasts a week has stopped being a block and become an omission.
BLOCKED = "blocked"
BLOCK_REASONS = ("awaiting-external-decision", "awaiting-integrator", "awaiting-landing-check", "premise-disproved")
BLOCK_DAYS = 7


def read_tsv(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {name: n for n, name in enumerate(head)}
    return idx, [l.split("\t") for l in lines[1:]]


def key_of(row, idx):
    return (row[idx[CARD]].strip(), row[idx[WHEN]].strip())


def block_of(row, idx):
    """(reason, date) for a blocked row whose reason is in the closed set, else ("", "")."""
    parts = row[idx[STATUS]].strip().split()
    if len(parts) < 2 or parts[0].strip(";,") != BLOCKED:
        return "", ""
    reason = parts[1].strip(";,")
    if reason not in BLOCK_REASONS:
        return "", ""
    m = re.search(r"(\d{4}-\d{2}-\d{2})", row[idx[STATUS]])
    return reason, (m.group(1) if m else "")


def first_word(row, idx):
    return row[idx[STATUS]].strip().split(" ")[0].strip(";,")


def tail(row, idx):
    parts = row[idx[STATUS]].strip().split()
    return " ".join(parts[1:]).strip(";,")


def is_returned(row, idx):
    return first_word(row, idx) in RETURNED


def is_words(row, idx):
    return first_word(row, idx) == WORDS


def routed(row, idx):
    return all(row[idx[f]].strip() for f in ROUTE)


def private_landing(row, idx):
    # Rule 187: a landing that is private is named in public only where the name is derivable. Such a row has no
    # public tree and no public integrator to fill, so it is counted and printed rather than routed.
    return bool(re.search(r"landing target:\s*private", row[idx[STATUS]], re.I))


def read_grandfathered(path):
    p = pathlib.Path(path)
    if not p.exists():
        return []
    out = []
    for line in p.read_text(encoding="utf-8").split("\n"):
        if not line.strip() or line.startswith("#") or line.startswith("card\t"):
            continue
        parts = line.split("\t")
        if len(parts) >= 2:
            out.append((parts[0].strip(), parts[1].strip()))
    return out


def check(dispatch, grandfathered, emit=False):
    idx, rows = read_tsv(dispatch)
    returned = [r for r in rows if is_returned(r, idx)]
    private = [r for r in returned if private_landing(r, idx)]
    blocked_rows = [(r, block_of(r, idx)) for r in rows if block_of(r, idx)[0]]
    desk_run = [r for r in returned if r[idx['acceptance']].strip() in NO_LANDING]
    missing = [r for r in returned if not routed(r, idx) and not private_landing(r, idx)
               and not block_of(r, idx)[0] and r[idx['acceptance']].strip() not in NO_LANDING]
    words = [r for r in rows if is_words(r, idx)]
    # 2026-12-27 (main): a card cut from today on names where it would land. Seventeen returned rows carry no target
    # tree at all, and the reason is not the ledger - it is that the card was cut without one, so when the return came
    # back there was nowhere to route it. Chasing those seventeen backwards is not the fix; refusing the next one is.
    # The rule starts at the date below, so the rows already in the table are not re-judged by it.
    # 2026-12-27 (main, second half): the 39 rows' defect was never the missing tree - 21 of them HAD a tree and none
    # of the 39 named an integrator. Checking only the tree would let a card cut tomorrow with a tree and no integrator
    # pass in silence, which is exactly the shape this night measured. Both cells are asked, with the same date edge.
    NO_TREE_FROM = datetime.date(2026, 12, 27)
    no_target = []
    for r in rows:
        if not r[idx['dispatched_at']].strip():
            continue
        if first_word(r, idx) in ('not-a-card', 'void', 'withdrawn', 'superseded', 'retired'):
            continue
        try:
            when = datetime.date.fromisoformat(r[idx['dispatched_at']].strip()[:10])
        except ValueError:
            continue
        if when < NO_TREE_FROM:
            continue
        if not r[idx['target_tree']].strip():
            no_target.append((r[idx['card']].strip(), r[idx['dispatched_at']].strip(), 'target_tree'))
        elif not r[idx['integrator']].strip() and r[idx['acceptance']].strip() not in NO_LANDING:
            no_target.append((r[idx['card']].strip(), r[idx['dispatched_at']].strip(), 'integrator'))
    missing_keys = {key_of(r, idx) for r in missing}
    grand = read_grandfathered(grandfathered)
    grand_set = set(grand)
    present = {key_of(r, idx): r for r in rows}

    if emit:
        for card, when in sorted(missing_keys):
            print("%s\t%s" % (card, when))
        return 0

    new = [k for k in missing_keys if k not in grand_set]
    stale = []
    for k in grand:
        if k not in present:
            stale.append((k, "the row is not in the ledger"))
        elif not (is_returned(present[k], idx) and not routed(present[k], idx) and not private_landing(present[k], idx)):
            stale.append((k, "the row no longer needs grandfathering"))

    for card, when in sorted(new):
        print("RETURN_ROUTE_NEW %s %s (returned and the row names no %s)"
              % (card, when, " or ".join(ROUTE)))
    for (card, when), why in sorted(stale):
        print("RETURN_ROUTE_STALE %s %s (%s; remove the entry)" % (card, when, why))
    for r in words:
        if not tail(r, idx):
            print("WORDS_ONLY_NO_REASON %s %s (a words-only row says why it carries no artifact)"
                  % (key_of(r, idx)[0], key_of(r, idx)[1]))
    bad_words = [r for r in words if not tail(r, idx)]
    today = datetime.date.today()
    blocked_bad = []
    for r, (reason, when) in blocked_rows:
        print("RETURN_ROUTE_BLOCKED %s %s %s" % (key_of(r, idx)[0], reason, when or "no date"))
        try:
            age = (today - datetime.date.fromisoformat(when)).days
        except ValueError:
            blocked_bad.append((key_of(r, idx)[0], "no date"))
            continue
        if age > BLOCK_DAYS:
            blocked_bad.append((key_of(r, idx)[0], "%d days" % age))
    # counted, not listed: eighty-nine lines on every run is a gate nobody reads, and the point is only that these rows
    # are NOT missing routing. A reader who wants one by name asks the table.
    if desk_run:
        print("DESK_RUN_NO_INTEGRATOR count=%d acceptance in (%s) - these cards' acceptance is run by the desk, so no lane "
              "lands them and an empty integrator is not a defect"
              % (len(desk_run), ', '.join(NO_LANDING)))
    for card, when, cell in no_target:
        print("DISPATCH_NO_TARGET %s dispatched %s with no %s (a card cut from 2026-12-27 on names where it lands and "
              "who lands it)" % (card, when, cell))
    for card, why in blocked_bad:
        print("RETURN_ROUTE_BLOCK_STALE %s blocked for %s (a block older than %d days is an omission)" % (card, why, BLOCK_DAYS))
    print("RETURN_ROUTE commit=%s returned_rows=%d missing=%d grandfathered=%d new=%d stale=%d words_only=%d private_landing=%d"
          % (_commit(), len(returned), len(missing_keys), len(missing_keys & grand_set), len(new), len(stale), len(words), len(private)))
    return 1 if (new or stale or bad_words or blocked_bad or no_target) else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    ap.add_argument("--grandfathered", default="docs/bridge/RETURN-ROUTE-GRANDFATHERED.tsv")
    ap.add_argument("--emit", action="store_true",
                    help="print the rows that are missing the cells, for seeding the file once")
    a = ap.parse_args()
    return check(a.dispatch, a.grandfathered, a.emit)


if __name__ == "__main__":
    sys.exit(main())
