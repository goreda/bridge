#!/usr/bin/env python3
"""A rule number is permanent: it may be retired, it may never be given to another rule.

Why (main, 2026-12-26): the clearance rule was added as rule 29 on 2026-12-23 (DESK-RULES-REVISIONS.md, revision 16).
By 2026-12-26 rule 29 in DESK-RULES.md was a rule about patches, and the clearance rule had lost its number - so a
tool docstring citing "rule 29" pointed at the wrong rule, and a seat reading it had no way to tell. That is not a
wrong citation; it is a number that moved. A number that can be reassigned makes every citation a guess.

So: two rules may not share a number, and a number that has been retired may not come back. The retired numbers live
in tools/rule-numbers-retired.txt, one per line, with the reason; the file starts empty because nothing has been
retired yet, and it exists so that the first retirement is a record and not an omission.

Usage: tools/check-rule-numbers.py [--rules PATH] [--retired PATH]
Exit: 0 = no duplicate number and no retired number in use, 1 = one of those, 2 = the rules file could not be read.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEADING = re.compile(r'^##\s+(\d+)\.\s+(.*)$')


def main(argv):
    rules = ROOT / 'docs/bridge/DESK-RULES.md'
    retired = ROOT / 'tools/rule-numbers-retired.txt'
    if '--rules' in argv:
        rules = pathlib.Path(argv[argv.index('--rules') + 1])
    if '--retired' in argv:
        retired = pathlib.Path(argv[argv.index('--retired') + 1])
    if not rules.is_file():
        print('RULE_NUMBERS_UNREADABLE %s' % rules)
        return 2
    seen, dupes = {}, []
    for ln in rules.read_text(encoding='utf-8').split('\n'):
        m = HEADING.match(ln.strip())
        if not m:
            continue
        n = int(m.group(1))
        if n in seen:
            dupes.append((n, seen[n], m.group(2)[:60]))
        else:
            seen[n] = m.group(2)[:60]
    dead = []
    if retired.is_file():
        for ln in retired.read_text(encoding='utf-8').split('\n'):
            ln = ln.strip()
            if not ln or ln.startswith('#'):
                continue
            try:
                n = int(ln.split('\t')[0])
            except ValueError:
                continue
            if n in seen:
                dead.append((n, seen[n]))
    for n, first, again in dupes:
        print('RULE_NUMBER_DUPLICATE %d: "%s" and "%s" share a number' % (n, first, again))
    for n, title in dead:
        print('RULE_NUMBER_REUSED %d: retired, and the file carries "%s"' % (n, title))
    print('RULE_NUMBERS rules=%d highest=%d duplicates=%d retired_in_use=%d'
          % (len(seen), max(seen) if seen else 0, len(dupes), len(dead)))
    if dupes or dead:
        print('RULE_NUMBERS_RED duplicates=%d retired_in_use=%d' % (len(dupes), len(dead)))
        return 1
    print('RULE_NUMBERS_OK duplicates=0 retired_in_use=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
