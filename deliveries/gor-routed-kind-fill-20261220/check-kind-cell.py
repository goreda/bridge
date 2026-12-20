#!/usr/bin/env python3
"""A comparison over a routed table may not read a blank kind cell as compatible (rule 132).

Classes, and none of them is silent:
  EMPTY_KIND   the inventory_type cell is blank - the table makes no statement, so it agrees with nothing
  UNRESOLVED   the cell says `unresolved` - a statement that the kind is not known here
  CONFLICT     the cell and the inventory name different kinds at the same (name, call site)
  AGREES       both name the same kind
An EMPTY_KIND fails the run; UNRESOLVED does not, because it is an answer.

usage: python3 check-kind-cell.py <routed-sites.tsv> <inventory.tsv>
"""
import sys

PREFIX = 'archive/gor/'

def norm(p):
    return p[len(PREFIX):] if p.startswith(PREFIX) else p

def main(routed_path, inv_path):
    inv = {}
    for ln in open(inv_path, encoding='utf-8'):
        if not ln.strip():
            continue
        c = ln.rstrip('\n').split('\t')
        if c[0] == 'kind':
            continue
        inv[(c[1], norm(c[2]))] = c[0]
    counts = {'EMPTY_KIND': 0, 'UNRESOLVED': 0, 'CONFLICT': 0, 'AGREES': 0, 'NO_INVENTORY_ROW': 0}
    rows = 0
    for ln in open(routed_path, encoding='utf-8'):
        if not ln.strip() or ln.startswith('#'):
            continue
        c = ln.rstrip('\n').split('\t')
        if c[0] == 'name':
            continue
        rows += 1
        cell = c[1] if len(c) > 1 else ''
        kind = inv.get((c[0], c[3]))
        if cell == '':
            counts['EMPTY_KIND'] += 1
        elif cell == 'unresolved':
            counts['UNRESOLVED'] += 1
        elif kind is None:
            counts['NO_INVENTORY_ROW'] += 1
        elif kind == cell:
            counts['AGREES'] += 1
        else:
            counts['CONFLICT'] += 1
    if rows == 0:
        print('KIND_CELL_NO_INPUT no routed rows under %s' % routed_path)
        return 1
    print('KIND_CELL rows=%d %s' % (rows, ' '.join('%s=%d' % (k, v) for k, v in counts.items())))
    return 1 if counts['EMPTY_KIND'] else 0

if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:3]))
