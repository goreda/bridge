#!/usr/bin/env python3
"""One answer to "is this directory a card?", shared by every gate that has to ask.

Measured 2026-12-31 14:34, the defect this file closes: removing a file from a payload subdirectory under `packets/` set
four gates answering the same question four ways. `check-packet-manifest` demanded a MANIFEST.tsv from a directory that
carries no card identity at all; giving it one made `check-cut-is-queued` read the directory as a card (its marker set
included `MANIFEST.tsv`) and demand a queue row; `check-card-acceptance` read it as a newly cut card with no acceptance;
`check-acceptance-names-its-directory` read it as a card whose acceptance did not name its own packet. None of those four
statements was true of that directory, and each gate was locally reasonable.

The rule, and where each part comes from (main, 2026-12-31 14:41):
  - `TASK.md`, `SPEC.md` or `SPEC.json` carry CARD IDENTITY. A directory with one of them is a card. `SPEC.md` is in on
    a measurement, not on taste: of the directories under packets/<stamp>/<name>, 257 carry SPEC.md and no TASK.md, so
    leaving it out would silently stop 257 real cards being measured - the failure this module exists to prevent.
  - `LANDING.txt` does NOT: it records a state, not an identity. A payload that once received a landing note would
    otherwise be read as a card, which is the same mistake one size smaller.
  - `MANIFEST.tsv` NEVER: it is a record OF a directory's bytes, and every gate that demanded one of a non-card proved
    that asking for a record cannot be what makes something a card.

Callers import this module; none of them keeps its own list.
"""
from __future__ import annotations

import os

# Measured 2026-12-31 14:42 over packets/<stamp>/<name>: 787 directories carry TASK.md, 257 carry SPEC.md and no
# TASK.md, 0 carry SPEC.json alone, 117 carry none of the three. SPEC.md is the older identity document and leaving it
# out would stop 257 real cards being measured - a card the gates cannot see is worse than a payload they measure once.
# LANDING.txt and MANIFEST.tsv stay out: one records a state, the other a directory's bytes.
CARD_MARKERS = ("TASK.md", "SPEC.md", "SPEC.json")
NOT_MARKERS = ("LANDING.txt", "MANIFEST.tsv", "run.sh")


def is_card(path):
    """(True, marker) when the directory carries card identity, (False, '') otherwise."""
    for name in CARD_MARKERS:
        if os.path.isfile(os.path.join(str(path), name)):
            return True, name
    return False, ""


def why_not(path):
    """A sentence for a gate that has to say why it did not measure a directory."""
    seen = [n for n in NOT_MARKERS if os.path.isfile(os.path.join(str(path), n))]
    if seen:
        return "carries %s and none of %s" % (", ".join(seen), ", ".join(CARD_MARKERS))
    return "carries none of %s" % ", ".join(CARD_MARKERS)


if __name__ == "__main__":
    import sys
    for p in sys.argv[1:]:
        ok, marker = is_card(p)
        print("CARD %s is_card=%s marker=%s %s" % (p, "yes" if ok else "no", marker or "-", "" if ok else why_not(p)))
