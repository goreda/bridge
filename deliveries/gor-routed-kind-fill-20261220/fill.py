#!/usr/bin/env python3
"""Fill the routed table's inventory_type cell from the inventory, and never leave it blank.

A blank cell reads as "no disagreement" to anything that compares the two tables, which is the opposite of what it
says: the routed table has no statement about the kind at that site. The fill writes the inventory's kind where the
same (name, call site) exists there, and `unresolved` where it does not (rule 132).

usage: python3 fill.py <routed-sites.tsv> <inventory.tsv> <out.tsv>
"""
import sys

PREFIX = 'archive/gor/'
UNRESOLVED = 'unresolved'

def norm(p):
    return p[len(PREFIX):] if p.startswith(PREFIX) else p

def main(routed_path, inv_path, out_path):
    inv = {}
    for ln in open(inv_path, encoding='utf-8'):
        if not ln.strip():
            continue
        c = ln.rstrip('\n').split('\t')
        if c[0] == 'kind':
            continue
        inv[(c[1], norm(c[2]))] = c[0]
    out = []
    filled = kept = unresolved = conflict = 0
    for ln in open(routed_path, encoding='utf-8'):
        if not ln.strip() or ln.startswith('#'):
            out.append(ln.rstrip('\n'))
            continue
        c = ln.rstrip('\n').split('\t')
        if c[0] == 'name':
            out.append(ln.rstrip('\n'))
            continue
        kind = inv.get((c[0], c[3]))
        if c[1]:
            kept += 1
            if kind and kind != c[1]:
                conflict += 1
        elif kind:
            c[1] = kind
            filled += 1
        else:
            c[1] = UNRESOLVED
            unresolved += 1
        out.append('\t'.join(c))
    open(out_path, 'w', encoding='utf-8').write('\n'.join(out) + '\n')
    print('FILL rows=%d kept=%d filled=%d unresolved=%d conflict_with_inventory=%d'
          % (filled + kept + unresolved, kept, filled, unresolved, conflict))

if __name__ == '__main__':
    main(*sys.argv[1:4])
