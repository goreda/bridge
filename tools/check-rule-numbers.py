#!/usr/bin/env python3
"""Rule numbers are unique, and a duplicate is refused with the existing rule's title.

A rule number that names two rules names nothing. This reads every `## <n>. <title>` heading in docs/bridge/DESK-RULES.md
and fails on a duplicate, quoting the number, both titles and the line of the first one, so the writer can see what they
collided with instead of being told a number is taken.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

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


HEADING = re.compile(r'^## (\d+)\. (.+?)\s*$')


def rules(path):
    out = []
    for n, line in enumerate(Path(path).read_text(encoding='utf-8').splitlines(), 1):
        m = HEADING.match(line)
        if m:
            out.append((int(m.group(1)), m.group(2), n))
    return out


def duplicates(rs):
    seen, dups = {}, []
    for num, title, line in rs:
        if num in seen:
            dups.append((num, seen[num][0], seen[num][1], title, line))
        else:
            seen[num] = (title, line)
    return dups


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--file', default='docs/bridge/DESK-RULES.md')
    ap.add_argument('--known', default='', help='file of duplicate numbers already recorded, one per line')
    ap.add_argument('--quiet', action='store_true')
    a = ap.parse_args()
    rs = rules(a.file)
    dups = duplicates(rs)
    known = set()
    if a.known:
        for line in Path(a.known).read_text(encoding='utf-8').splitlines():
            line = line.split('#', 1)[0].strip()
            if line.isdigit():
                known.add(int(line))
    new = [d for d in dups if d[0] not in known]
    if not a.quiet:
        print('RULE_NUMBERS commit=%s rules=%d highest=%d duplicates=%d known=%d new=%d'
              % (_commit(), len(rs), max((r[0] for r in rs), default=0), len(dups), len(dups) - len(new), len(new)))
        # What this number counts, said in the output rather than in a commit message. On 2026-12-23 the numbered
        # rules moved to docs/bridge/RULES-ARCHIVE.md and then to a private repository, and a doctrine file replaced
        # them; a count whose denominator a reader cannot open is a number nobody outside can check, so the scope
        # travels with it (main, 2026-12-23 11:46).
        print('RULE_NUMBERS scope: public doctrine only (%s); the private archive is not counted'
              % a.file)
    for num, title, line, title2, line2 in dups:
        tag = 'KNOWN' if num in known else 'DUPLICATE'
        print('RULE_NUMBERS %s %d: %r (line %d) and %r (line %d)' % (tag, num, title, line, title2, line2))
    if new:
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
