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
RETURNED = ("returned", "returned-accepted", "returned-unlanded")
WORDS = "words-only"


def read_tsv(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {name: n for n, name in enumerate(head)}
    return idx, [l.split("\t") for l in lines[1:]]


def key_of(row, idx):
    return (row[idx[CARD]].strip(), row[idx[WHEN]].strip())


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
    missing = [r for r in returned if not routed(r, idx) and not private_landing(r, idx)]
    words = [r for r in rows if is_words(r, idx)]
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
    print("RETURN_ROUTE commit=%s returned_rows=%d missing=%d grandfathered=%d new=%d stale=%d words_only=%d private_landing=%d"
          % (_commit(), len(returned), len(missing_keys), len(missing_keys & grand_set), len(new), len(stale), len(words), len(private)))
    return 1 if (new or stale or bad_words) else 0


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
