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
import pathlib
import re
import sys

SURFACES = ("docs/DISPATCH.tsv", "docs/bridge/CLEARANCE.tsv", "docs/bridge/RETURN-CORRECTIONS-20261224.tsv",
            "docs/bridge/SOURCE-BASIS.tsv", "docs/bridge/UNDISPATCHED-PACKETS.tsv", "docs/bridge/BLOCKED-ON-FREEZE.tsv")

# Each pattern is a locator a reader could follow into a private record.
# "Public" is read from the tree, not from a list of filenames: a citation is public when the file it names is in
# this repository. A path:line whose file is not in the tree is a name only we can resolve, which is what a locator
# is - it tells a stranger the shape of our tooling and nothing about the row (2026-12-24).
CITATION = re.compile(r"\b([A-Za-z0-9_./-]+\.(?:md|tsv|txt|py|sh)):(\d+)")

PATTERNS = (
    (re.compile(r"desk:card/"), "a desk card key"),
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
            for m in CITATION.finditer(line):
                if not pathlib.Path(m.group(1)).is_file():
                    print("DESK_LOCATOR %s:%d cites %s, which is not a file in this tree" % (path, i, m.group(0)))
                    bad += 1
            for rx, what in PATTERNS:
                if rx.search(line):
                    print("DESK_LOCATOR %s:%d %s: %s" % (path, i, what, rx.search(line).group(0)))
                    bad += 1
    # The verdict names its own scope, because a bare OK reads as "no private reference at all" and this gate looks
    # for four things only (main, 2026-12-24). It does not cover product-side references - a landing revision, a
    # packet path, a manifest digest, a return-ledger line - which the bridge carries by design.
    scope = ("looked for: a desk card key, the custody store's name, the held-by-desk phrase, a byte size, and a "
             "path:line whose file is not in this tree. NOT covered: product landing revisions, packet paths, "
             "manifest digests, return-ledger line references")
    if bad:
        print("NO_DESK_LOCATORS_RED lines=%d findings=%d (%s)" % (seen, bad, scope))
        return 1
    print("NO_DESK_LOCATORS_OK lines=%d findings=0 (%s)" % (seen, scope))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
