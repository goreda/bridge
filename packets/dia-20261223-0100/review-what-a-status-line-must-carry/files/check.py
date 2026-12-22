#!/usr/bin/env python3
"""Measures one answer against this card's claims.

This packet ships no product source: the bridge is readable by anyone. The bytes the card reviews travel
in the private payload the SPEC names, and this checker knows their paths, line counts and digests from
files/pins.tsv. It proves the answer is complete and located inside the files the card declares, not that
the reading is right - the reading is the reviewer's.

Usage: python3 files/check.py <answer file> | python3 files/check.py --ids | --declared
"""
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
CLAIMS = HERE / 'claims.tsv'
PINS = HERE / 'pins.tsv'
VERDICTS = ('settled', 'not-settled', 'not-applicable')
LINE = re.compile(r'^CLAIM\s+(\S+)\s+verdict=(\S+)\s+evidence=(\S+)(?:\s+reason=(.*))?$')


def claim_ids():
    return [r.split('\t')[0].strip() for r in CLAIMS.read_text(encoding='utf-8').splitlines() if r.strip()]


def declared():
    out = {}
    rows = PINS.read_text(encoding='utf-8').splitlines()[1:]
    for row in rows:
        c = row.split('\t')
        if len(c) < 6:
            continue
        path = c[1].strip()
        if not path or path == '-':
            continue
        span = c[2]
        total = int(span.split('-')[-1]) if '-' in span else int(span or 0)
        out[path] = total
    return out


def main(argv):
    ids = claim_ids()
    files = declared()
    if '--ids' in argv:
        print('\n'.join(ids))
        return 0
    if '--declared' in argv:
        for path in sorted(files):
            print('%s\t%d' % (path, files[path]))
        return 0
    if len(argv) < 2:
        print('usage: check.py <answer file> | --ids | --declared', file=sys.stderr)
        return 2
    text = pathlib.Path(argv[1]).read_text(encoding='utf-8')
    seen, failures = {}, []
    for n, raw in enumerate(text.splitlines(), 1):
        line = raw.strip()
        if not line:
            continue
        m = LINE.match(line)
        if not m:
            failures.append('line %d is not a CLAIM line' % n)
            continue
        cid, verdict, evidence, _reason = m.groups()
        if cid not in ids:
            failures.append('line %d answers %s, which this card does not name' % (n, cid))
            continue
        if cid in seen:
            failures.append('line %d answers %s a second time' % (n, cid))
            continue
        seen[cid] = verdict
        if verdict not in VERDICTS:
            failures.append('line %d gives %s a verdict outside settled/not-settled/not-applicable' % (n, cid))
        cites = [c for c in evidence.split(';') if c]
        if verdict == 'settled' and not cites:
            failures.append('line %d settles %s with no citation' % (n, cid))
        for cite in cites:
            if ':' not in cite:
                failures.append('line %d cites %r without a line number' % (n, cite))
                continue
            path, _, num = cite.rpartition(':')
            if not num.isdigit():
                failures.append('line %d cites %r with no numeric line' % (n, cite))
                continue
            if path not in files:
                failures.append('line %d cites %s, which this card does not declare' % (n, path))
                continue
            if not 1 <= int(num) <= files[path]:
                failures.append('line %d cites %s:%s, outside the %d lines this card declares for it' % (n, path, num, files[path]))
    for cid in ids:
        if cid not in seen:
            failures.append('%s is not answered' % cid)
    for f in failures:
        print('FAIL %s' % f)
    print('RECEIPT claims=%d answered=%d failures=%d' % (len(ids), len(seen), len(failures)))
    return 0 if not failures else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
