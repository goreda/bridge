#!/usr/bin/env python3
"""Every acceptance transition between two refs, named, with the commit that carried it.

A row's acceptance state may only change when a measurement changes it, and a state that moves without a name is the
thing this tool exists to stop. It reads the column by its header, not by its position: the ledger has gained columns
twice in two days, and a positional read called one column by another column's name.

  acceptance-transitions.py [--from REV] [--to REV]     default: the last commit that changed the file, and HEAD

Prints one line per card whose rows changed, then a count. A card that holds more than one row is printed as such,
because two rows for one card make one card count as two and that is how a count grows without a row arriving.
"""
import argparse
import collections
import subprocess
import sys


def rows(rev, path):
    out = subprocess.run(['git', 'show', '%s:%s' % (rev, path)], capture_output=True, text=True)
    if out.returncode != 0:
        print('ACCEPTANCE_TRANSITIONS_NO_INPUT git could not read %s at %s: %s'
              % (path, rev, out.stderr.strip()[:160]))
        raise SystemExit(1)
    lines = out.stdout.splitlines()
    if not lines:
        print('ACCEPTANCE_TRANSITIONS_NO_INPUT %s at %s is empty' % (path, rev))
        raise SystemExit(1)
    hdr = lines[0].split('\t')
    if 'acceptance' not in hdr:
        print('ACCEPTANCE_TRANSITIONS_NO_INPUT %s at %s has no acceptance column' % (path, rev))
        raise SystemExit(1)
    i = hdr.index('acceptance')
    return [(p[0], p[i] or '(blank)') for p in (l.split('\t') for l in lines[1:]) if len(p) > i]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--from', dest='frm', default='')
    ap.add_argument('--to', default='HEAD')
    ap.add_argument('--path', default='docs/DISPATCH.tsv')
    a = ap.parse_args()
    frm = a.frm
    if not frm:
        frm = subprocess.run(['git', 'log', '-1', '--format=%H~1', '--', a.path],
                             capture_output=True, text=True).stdout.strip()
    if not frm:
        print('ACCEPTANCE_TRANSITIONS_NO_INPUT no earlier commit for %s' % a.path)
        return 1
    old, new = rows(frm, a.path), rows(a.to, a.path)
    oc, nc = collections.Counter(old), collections.Counter(new)
    moved = []
    for key in set(oc) | set(nc):
        if oc.get(key, 0) != nc.get(key, 0):
            moved.append((key[0], key[1], oc.get(key, 0), nc.get(key, 0)))
    by_card = collections.Counter(k for k, _ in new)
    multi = {k: n for k, n in by_card.items() if n > 1}
    for card, state, was, now in sorted(moved):
        print('ACCEPTANCE_MOVED card=%s state=%s rows_before=%d rows_after=%d' % (card, state, was, now))
    print('ACCEPTANCE_TRANSITIONS from=%s to=%s rows_before=%d rows_after=%d moved=%d cards_with_more_than_one_row=%d '
          'extra_rows=%d' % (frm[:9], a.to[:9], len(old), len(new), len(moved), len(multi),
                             sum(n - 1 for n in multi.values())))
    return 0


if __name__ == '__main__':
    sys.exit(main())
