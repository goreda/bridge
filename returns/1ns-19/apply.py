#!/usr/bin/env python3
"""1ns-19: dry-run of returns/1ns-8/LEDGER-PATCH.tsv on a COPY of the ledger.
Usage: python3 apply.py LEDGER.tsv LEDGER-PATCH.tsv LEDGER.patched.tsv
Replaces the evidence cell (column 7) for each patch row id. Never writes the input."""
import sys, difflib
led, patch, out = sys.argv[1:4]
EV = 6
raw = open(led, 'rb').read().decode('utf-8')
lines = raw.split('\n')
trail = lines[-1] == ''
if trail: lines.pop()
rows = [l.split('\t') for l in lines]
idx = {}
for i, r in enumerate(rows):
    idx.setdefault(r[0], []).append(i)
praw = open(patch, 'rb').read().decode('utf-8').split('\n')
praw = [l for l in praw if l != ''][1:]
changed = 0
orig = [r[:] for r in rows]
for l in praw:
    rid, old, new = l.split('\t')
    hits = idx.get(rid, [])
    assert len(hits) == 1, (rid, 'ids found', len(hits))
    r = rows[hits[0]]
    assert r[EV] == old, (rid, 'old evidence cell mismatch')
    r[EV] = new
    changed += 1
open(out, 'wb').write(('\n'.join('\t'.join(r) for r in rows) + ('\n' if trail else '')).encode('utf-8'))
nchg = sum(1 for a, b in zip(orig, rows) if a != b)
other = sum(1 for a, b in zip(orig, rows) for j in range(len(a)) if j != EV and a[j] != b[j])
print('patch rows applied:', changed)
print('rows changed:', nchg)
print('lines before/after:', len(orig), len(rows))
print('cells changed outside evidence column:', other)
for a, b in zip(orig, rows):
    if a != b:
        sm = difflib.SequenceMatcher(None, a[EV], b[EV], autojunk=False)
        d = ['"%s" -> "%s"' % (a[EV][i1:i2], b[EV][j1:j2]) for t, i1, i2, j1, j2 in sm.get_opcodes() if t != 'equal']
        print(a[0] + ': ' + '; '.join(d))
