#!/usr/bin/env python3
"""A correction that republishes what it corrects has not corrected anything.

WHAT THIS GATE CLAIMS, and what it does not (main, 2026-12-28 12:06): it measures the WORKING TREE. The bridge
is public and clonable - `git ls-remote` answers with no credentials - so the names a commit removes stay in that
commit's history forever, one `git log -p` away. This is working-tree discipline: a reader of the documents does
not see the names. It is not containment, and a gate named "public surface" would state a property it cannot
establish, which is worse than no gate because everyone downstream assumes the property.

The question this gate asks is not "does the file now say the right thing" but
"does the file still contain the thing it was removing". A note that declares a
class of names held elsewhere, in a file that still carries those names, has
published them twice: once in the body and once in the sentence claiming they
are gone.

  declaration present + tokens present  -> RED   (republication)
  declaration present + no tokens       -> GREEN (corrected)
  no declaration                        -> GREEN (not this gate's business)

Main, 2026-12-28 11:49: "A CORRECTION THAT REPUBLISHES WHAT IT CORRECTS HAS NOT
CORRECTED ANYTHING". The first version of the QUEUE-1NS note did exactly that:
33 product names in the correction block while 75 occurrences sat in the rows.

Usage: check-correction-republishes.py [FILE...]   (default: every top-level *.md)
Exit 0 green, 1 red, 2 a file that could not be read.
"""
import re, sys, os

# A declaration is a statement about where a class of NAMES lives, not any sentence containing "not here".
# 2026-12-28: the loose form matched ordinary prose - "G1188 ... is not here: its substance was never delivered" -
# and reported INBOX-1NS.md as declaring when it claims nothing. A detector that reads a denial of presence as a
# privacy claim makes the gate's population a fact about its regex, not about the documents.
DECLARATION = re.compile(
    r"(held (?:in|by) the private record|names? (?:are|is) (?:the )?private|"
    r"private record (?:holds|with the rows)|names? went in the same pass|"
    r"not published here|does not publish)", re.I)

TOKENS = [
    ("swift_name", re.compile(r"\b[A-Za-z][A-Za-z0-9_+]*\.swift\b")),
    ("sources_path", re.compile(r"\bSources/[A-Za-z0-9_+./-]+")),
]

def default_files():
    """No argument means every top-level document, not a list I keep in step by
    hand: a file added tomorrow is in scope without anyone remembering to add it."""
    import glob
    return sorted(glob.glob("*.md"))


def scan(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        lines = fh.read().split("\n")
    decl = [(i + 1, l) for i, l in enumerate(lines) if DECLARATION.search(l)]
    hits = []
    for kind, pat in TOKENS:
        for i, l in enumerate(lines):
            for m in pat.finditer(l):
                hits.append((i + 1, kind, m.group(0)))
    return decl, hits


CLAIM = ("claim=declaration-matches-body: this gate measures whether a document's statement about itself "
         "matches its own body. It does not measure containment (the bridge is public and clonable) and it does "
         "not measure anonymisation (a label beside a unique type name still resolves to its file).")


def brief_line(rows):
    """One loud line for prepush: while this reports instead of refusing, the
    counts have to be in front of whoever is pushing, not in a quiet log."""
    if not rows:
        return "CORRECTION_REPUBLISHES_REPORT clean - no document both declares and carries " + CLAIM
    body = " ".join(f"{os.path.basename(f)} {n}/{d}" for f, n, d in rows)
    return ("CORRECTION_REPUBLISHES_REPORT mode=report gate=refuses-after-body-pass "
            + body + " (occurrences/distinct names still carried by documents that "
            "declare them held privately) " + CLAIM)


def main(argv):
    brief = "--brief" in argv
    argv = [a for a in argv if a != "--brief"]
    files = argv[1:] or default_files()
    red = False
    missing = 0
    rows = []
    for path in files:
        if not os.path.exists(path):
            if not brief:
                print(f"MISSING {path}")
            missing += 1
            continue
        decl, hits = scan(path)
        if not decl:
            if not brief:
                print(f"GREEN {path} no-declaration (out of scope)")
            continue
        distinct = sorted({t for _, _, t in hits})
        if not hits:
            if not brief:
                print(f"GREEN {path} declared={len(decl)} tokens=0")
            continue
        red = True
        rows.append((path, len(hits), len(distinct)))
        if brief:
            continue
        print(f"RED {path} declared_at={decl[0][0]} "
              f"tokens={len(hits)} distinct={len(distinct)} "
              f"first_line={hits[0][0]}")
        for tok in distinct[:5]:
            ln = next(l for l, _, t in hits if t == tok)
            print(f"  still-present line {ln}: {tok}")
        if len(distinct) > 5:
            print(f"  ... and {len(distinct) - 5} more distinct")
    if brief:
        print(brief_line(rows))
        print("CORRECTION_REPUBLISHES_RED" if red else "CORRECTION_REPUBLISHES_OK")
        return 1 if red else 0
    if missing:
        print("CORRECTION_REPUBLISHES_NOT_MEASURABLE missing=%d - a declaration names no readable token" % len(missing))
        return 2
    print("CORRECTION_REPUBLISHES " + ("red" if red else "green"))
    print("CORRECTION_REPUBLISHES_RED" if red else "CORRECTION_REPUBLISHES_OK")
    return 1 if red else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
