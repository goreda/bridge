#!/usr/bin/env python3
"""The AA batch counter is derived from the file, not remembered.

docs/ARCHITECT-INBOX.md carries one line beginning "BATCH COUNTER: highest landed N ...; next M."
That line went stale while the text around it stayed correct: the fix that said "derived from the
highest heading" landed, and the numbers in it did not move, so a checkpoint read "highest landed 52,
next 53" in a file whose highest heading was "## AA BATCH 56". A sentence that describes a derivation
is not a derivation.

This is the derivation, and it is also the gate: --check (the default) fails when the two numbers and
the highest heading disagree, --write puts them right. Nothing else in the file is touched.

    python3 Tests/Structure/aa_inbox_counter_test.py            # check, exit 1 on disagreement
    python3 Tests/Structure/aa_inbox_counter_test.py --write     # rewrite the two numbers

This tool writes the main copy of the inbox; never run it against the delivery tree. There the file is a
one-line pointer to main, so --write follows the pointer, pastes main's whole text into the pointer file
and commits the owner's words into a tree that ships code (2026-12-20 01:37, fixed forward in e5f6cfc57).
Run it where the record lives, or let the check follow the pointer and write nothing.
"""
import re
import sys
from pathlib import Path

POINTER_MARKER = "The live inbox is"


def read_inbox(path):
    """The inbox text, following the pointer.

    Records live on main (block 2497 section 4): this branch's copy is one line naming main's, so a
    test that reads only the tree would fail on a tree that is correct. A pointer is followed to
    origin/main; a tree with no origin/main ref reports that instead of inventing a number.
    """
    text = Path(path).read_text(errors="replace")
    if not text.lstrip().startswith(POINTER_MARKER):
        return text
    import subprocess
    root = Path(path).resolve().parents[1]  # <root>/docs/ARCHITECT-INBOX.md
    out = subprocess.run(["git", "-C", str(root), "show", "origin/main:docs/ARCHITECT-INBOX.md"],
                         capture_output=True, text=True)
    if out.returncode != 0 or not out.stdout.strip():
        return "UNREAD: the inbox on this branch is a pointer to main and origin/main is not fetched"
    return out.stdout


def find_inbox(start):
    """The inbox sits at the repository root, and this test sits under archive/gor/Tests/Structure,
    so the depth is not fixed: walk up until the file is found rather than counting parents."""
    d = Path(start).resolve()
    for _ in range(10):
        candidate = d / 'docs' / 'ARCHITECT-INBOX.md'
        if candidate.exists():
            return candidate
        if d == d.parent:
            break
        d = d.parent
    return Path(start).resolve().parents[2] / 'docs' / 'ARCHITECT-INBOX.md'


INBOX = find_inbox(__file__)
HEADING = re.compile(r'^## AA BATCH (\d+)\b', re.M)
COUNTER = re.compile(r'(BATCH COUNTER: highest landed )(\d+)( .*?; next )(\d+)(\.)', re.S)


def highest_heading(text):
    numbers = [int(m.group(1)) for m in HEADING.finditer(text)]
    return max(numbers) if numbers else None


def main(argv):
    write = '--write' in argv
    if not INBOX.exists():
        print(f'no {INBOX}')
        return 1
    text = read_inbox(INBOX)
    top = highest_heading(text)
    if top is None:
        print('no "## AA BATCH n" heading in the file; nothing to derive from')
        return 1
    m = COUNTER.search(text)
    if not m:
        print('no "BATCH COUNTER: highest landed N ...; next M." line in the file')
        return 1
    landed, nxt = int(m.group(2)), int(m.group(4))
    want_next = top + 1
    if write:
        if landed == top and nxt == want_next:
            print(f'counter already derived: highest landed {landed}, next {nxt}')
            return 0
        fixed = text[:m.start()] + f'{m.group(1)}{top}{m.group(3)}{want_next}{m.group(5)}' + text[m.end():]
        INBOX.write_text(fixed)
        print(f'counter rewritten: highest landed {landed} -> {top}, next {nxt} -> {want_next}')
        return 0
    problems = []
    if landed != top:
        problems.append(f'counter says highest landed {landed}, the highest heading is {top}')
    if nxt != want_next:
        problems.append(f'counter says next {nxt}, the highest heading is {top} so next is {want_next}')
    if problems:
        for p in problems:
            print(f'COUNTER_MISMATCH {p}')
        print('run: python3 Tests/Structure/aa_inbox_counter_test.py --write')
        return 1
    print(f'counter agrees with the file: highest landed {landed}, next {nxt}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
