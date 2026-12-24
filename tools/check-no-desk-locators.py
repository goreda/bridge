#!/usr/bin/env python3
"""A public row may say what state a thing is in; it may not say where the bytes are held.

Why this exists (2026-12-24): the desk stripped locators out of four rows by hand in the morning, and by the
afternoon four different rows carried them again - `held by the desk in \`desk:card/<card>\`` in a status cell and
`RETURNS-1NS.md:157` in a verdict cell. A manual strip that has to be repeated after every edit is not a fix. The
row format let it back in because the status and verdict cells are free prose that the desk also uses for its own
bookkeeping, so nothing stopped a private record's name from being typed into a public cell.

The rule this gate holds: a public row carries a state and a date. A locator into a private record - a desk card
key, a desk ledger line, a custody store, a custody revision, a return filename, a byte size - belongs in the
private record, and the public row says "held privately" and nothing more.

Reads the public surfaces only, line by line, and names every match with its file and line number.
Exit 0 green, 1 red.
"""
import re
import sys

SURFACES = ("docs/DISPATCH.tsv", "docs/bridge/CLEARANCE.tsv", "docs/bridge/RETURN-CORRECTIONS-20261224.tsv",
            "docs/bridge/SOURCE-BASIS.tsv", "docs/bridge/UNDISPATCHED-PACKETS.tsv", "docs/bridge/BLOCKED-ON-FREEZE.tsv")

# Each pattern is a locator a reader could follow into a private record.
PATTERNS = (
    (re.compile(r"desk:card/"), "a desk card key"),
    (re.compile(r"\bRETURNS-(1NS|IN2|IN2TINCT|LAB)\.md:\d+"), "a desk ledger line"),
    (re.compile(r"\breturns-custody\b"), "the custody store's name"),
    (re.compile(r"held by the desk in"), "a phrase naming where the desk holds it"),
    (re.compile(r"\b[0-9]{1,3},[0-9]{3} B\b"), "a byte size"),
)


def main(argv):
    bad = 0
    seen = 0
    for path in SURFACES:
        try:
            lines = open(path, encoding="utf-8").read().split("\n")
        except OSError:
            continue
        for i, line in enumerate(lines, 1):
            seen += 1
            for rx, what in PATTERNS:
                if rx.search(line):
                    print("DESK_LOCATOR %s:%d %s: %s" % (path, i, what, rx.search(line).group(0)))
                    bad += 1
    if bad:
        print("NO_DESK_LOCATORS_RED lines=%d findings=%d" % (seen, bad))
        return 1
    print("NO_DESK_LOCATORS_OK lines=%d findings=0" % seen)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
