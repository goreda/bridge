#!/usr/bin/env python3
"""implement-expose-observation-presence: the baseline bytes and the named line hashes.

This is a packet check, not a product test: it proves the slice the card is written against is the slice the
packet carries, and that each named line still has the digest the card recorded. The product change itself is
NOT_RUN here and belongs to the product lane.
"""
import csv
import hashlib
import sys
from pathlib import Path


def rows(p):
    with open(p, newline='') as f:
        return list(csv.DictReader(f, delimiter='	'))


def digest(b):
    return hashlib.sha256(b).hexdigest()


checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


p, = rows('files/pins.tsv')
first_line = 1  # the packet carries the whole slice, so anchor line numbers are 1-based file lines
if p['shipped_file'] == '-':
    # the payload's AUTHORIZATION.txt opens with two named pin lines and then one member row per file; read the
    # rows that carry three fields rather than assuming the first line is a header.
    _auth = [l.split('\t') for l in Path('AUTHORIZATION.txt').read_text(encoding='utf-8').splitlines()
             if l.count('\t') == 2 and l.strip()]
    _path, _bytes, _sha = _auth[0]
else:
    _path, _bytes, _sha = p['shipped_file'], p['bytes'], p['sha256']
data = Path(_path).read_bytes()
check('the-carried-slice-is-the-pinned-bytes',
      len(data) == int(_bytes) and digest(data) == _sha,
      'carried %d bytes sha256 %s, the payload says %s bytes sha256 %s' % (len(data), digest(data)[:16], _bytes, str(_sha)[:16]))

lines = data.splitlines(keepends=True)
check('the-carried-slice-has-the-pinned-line-count',
      len(lines) == int(p['lines']),
      'lines=%d' % len(lines))

a = rows('files/anchors.tsv')
check('the-packet-names-anchors', len(a) > 0, 'anchors=%d' % len(a))
bad = []
for r in a:
    i = int(r['line']) - first_line
    if not 0 <= i < len(lines) or digest(lines[i]) != r['sha256']:
        bad.append(r['line'])
check('each-named-line-hash-matches', not bad,
      'checked %d anchors; mismatched lines: %s' % (len(a), ','.join(bad) if bad else 'none'))

for name, ok, detail in checks:
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
fails = sum(1 for _, ok, _ in checks if not ok)
print('CHECKS implement-expose-observation-presence checks=%d fail=%d' % (len(checks), fails))
sys.exit(1 if fails else 0)
