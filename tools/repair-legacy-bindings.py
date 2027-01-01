#!/usr/bin/env python3
"""repair-legacy-bindings.py - move a legacy cell's binding to the row that still carries the same value.

Why (2027-01-01, main): the column gate went red on 21 rows because two HAND edits to docs/DISPATCH.tsv changed
those rows' lines without carrying their legacy bindings. The gate was right; the edit was the fault. This tool
repairs the binding and nothing else.

Which rows need a binding is not a guess - it is the gate's own question: a row needs one when its cell matches a
column's `legacy_rule` and the baseline has no entry for (its line hash, that column). Orphan entries are paired
with those rows on (column, value), which cannot move a value: the value has to be equal to pair, so a repair that
changed one could not match at all. The baseline is never re-seeded and no value is ever rewritten.

    tools/repair-legacy-bindings.py --write            # move the bindings, print every move
    tools/repair-legacy-bindings.py                    # report only
"""
import argparse
import hashlib
import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clearance_state as cs  # noqa: E402


def sha(line):
    return hashlib.sha256(line.encode('utf-8')).hexdigest()


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--legacy', default='docs/DISPATCH-COLUMN-LEGACY.tsv')
    ap.add_argument('--write', action='store_true')
    a = ap.parse_args(argv)

    raw = io.open(a.legacy, encoding='utf-8').read().split('\n')
    comments = [l for l in raw if l.startswith('#')]
    entries = {}
    for l in raw:
        if not l.strip() or l.startswith('#') or l.startswith('row_sha256'):
            continue
        p = l.split('\t')
        if len(p) >= 3:
            entries[(p[0].strip(), p[1].strip())] = p[2]

    new_lines = [l for l in io.open(a.dispatch, encoding='utf-8').read().split('\n') if l.strip()]
    head = new_lines[0].split('\t')
    i_card = head.index('card')
    current_hashes = {sha(l) for l in new_lines[1:]}
    rules = cs.spec_rules()

    orphans = {}
    for (row_sha, column), value in entries.items():
        if row_sha not in current_hashes:
            orphans.setdefault((column, value.strip()), []).append(row_sha)

    moved, unmatched, missing = [], [], []
    for line in new_lines[1:]:
        cells = line.split('\t')
        h = sha(line)
        for col_i, column in enumerate(head):
            r = rules.get(column) or {}
            leg = r.get('legacy_rule')
            if not leg or col_i >= len(cells):
                continue
            value = cells[col_i].strip()
            if not value or not re.match(leg, value):
                continue
            if (h, column) in entries:
                continue
            pool = orphans.get((column, value), [])
            if not pool:
                missing.append((cells[i_card].strip(), column, value))
                continue
            old_sha = pool.pop()
            entries.pop((old_sha, column))
            entries[(h, column)] = value
            moved.append((cells[i_card].strip(), column, value, old_sha[:12], h[:12]))

    if a.write:
        with io.open(a.legacy, 'w', encoding='utf-8', newline='') as f:
            for c in comments:
                f.write(c + '\n')
            f.write('row_sha256\tcolumn\tvalue\n')
            for (row_sha, column) in sorted(entries):
                f.write('%s\t%s\t%s\n' % (row_sha, column, entries[(row_sha, column)]))

    for card, column, value in missing:
        print('REPAIR_NO_ORPHAN card=%s column=%s value=%s - a value with no orphan entry, left alone'
              % (card, column, value))
    for card, column, value, old_sha, new_sha in moved:
        print('MOVED card=%s column=%s value=%s before=%s after=%s value_changed=no'
              % (card, column, value, old_sha, new_sha))
    print('REPAIR_LEGACY_BINDINGS moved=%d no_orphan=%d entries=%d write=%s'
          % (len(moved), len(missing), len(entries), 'yes' if a.write else 'check'))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
