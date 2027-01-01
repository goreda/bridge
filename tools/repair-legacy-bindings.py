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
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clearance_state as cs  # noqa: E402


def sha(line):
    return hashlib.sha256(line.encode('utf-8')).hexdigest()


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--legacy', default='docs/DISPATCH-COLUMN-LEGACY.tsv')
    ap.add_argument('--rebind', '--write', dest='write', action='store_true',
                    help='write the moved bindings (the writing side of the rule)')
    ap.add_argument('--changed', action='store_true',
                    help='only rows this branch changed against --against; the push side reads this')
    ap.add_argument('--against', default='HEAD', help='the revision --changed compares the ledger to')
    ap.add_argument('--check', action='store_true',
                    help='verify only, never write: red when a changed row lost its binding')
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
    # --changed narrows the question to the rows this branch wrote. It is how the writing side asks "did the rows I
    # just wrote carry their bindings", and how the push side asks the same question without touching the tree.
    changed_only = set()
    if a.changed:
        old = subprocess.run(['git', 'show', '%s:%s' % (a.against, a.dispatch)], capture_output=True, text=True).stdout
        if not old.strip():
            print('REPAIR_REFUSED --changed cannot read %s:%s' % (a.against, a.dispatch))
            return 2
        before = {sha(l) for l in old.split('\n') if l.strip()}
        changed_only = {sha(l) for l in new_lines[1:] if sha(l) not in before}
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
            if changed_only and h not in changed_only:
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
    # The line says WHICH FILE it looked at (main, 2027-01-01): the scope is bound to docs/DISPATCH.tsv today, and a
    # ledger split into two files would leave this gate quietly measuring half of it. A scope a reader can see is a
    # scope someone can widen.
    print('REPAIR_LEGACY_BINDINGS moved=%d no_orphan=%d entries=%d scope=%s window=%s write=%s'
          % (len(moved), len(missing), len(entries), a.dispatch,
             'changed-vs-%s' % a.against if a.changed else 'all', 'yes' if a.write else 'check'))
    if moved and not a.write:
        # The red names the rows and the command, so the fix is a copy, not a memory: a gate that says only "red"
        # leaves the repair to whoever remembers what it was.
        print('REPAIR_NEEDED %d row(s) changed without their binding in %s; fix: python3 tools/repair-legacy-bindings.py%s --rebind'
              % (len(moved), a.dispatch, ' --changed --against %s' % a.against if a.changed else ''))
        # 2027-01-01 (the croupier, on this tool's first push): the counter line above ends in `write=check`, which is
        # not a verdict token, so prepush's classifier read the run as class=none and REFUSED it - a gate that measured
        # and said so was refused for not saying so in the one word the threshold reads. One verdict line, last, like
        # every other gate: the counters stay, and the class is the token.
        print('REPAIR_LEGACY_BINDINGS_RED moved=%d no_orphan=%d entries=%d - a row changed without its binding'
              % (len(moved), len(missing), len(entries)))
        return 1
    print('REPAIR_LEGACY_BINDINGS_OK moved=0 no_orphan=%d entries=%d write=%s'
          % (len(missing), len(entries), 'yes' if a.write else 'check'))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
