#!/usr/bin/env python3
"""A queue row's manifest count is read from the packet's MANIFEST.tsv, never typed by hand.

Usage: tools/check-queue-manifest-counts.py [queue file ...]

For every queue row that names a packet path and carries `PACKET_MANIFEST_OK rows=N`, the packet's MANIFEST.tsv row count
(data rows, header excluded) must equal N. A row whose packet is not on the tree is reported as UNCHECKED, not as a pass.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FILES = sys.argv[1:] or ['QUEUE-1NS.md', 'QUEUE-IN2TINCT.md']
ROW = re.compile(r'`(packets/[^`]+)`')
COUNT = re.compile(r'PACKET_MANIFEST_OK rows=(\d+)')
bad = checked = unchecked = 0
for name in FILES:
    path = ROOT / name
    if not path.is_file():
        continue
    for n, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        m = ROW.search(line)
        c = COUNT.search(line)
        if not m or not c:
            continue
        packet = ROOT / m.group(1)
        man = packet / 'MANIFEST.tsv'
        if not man.is_file():
            print('UNCHECKED %s:%d %s (no MANIFEST.tsv at that path)' % (name, n, m.group(1)))
            unchecked += 1
            continue
        rows = len([l for l in man.read_text(encoding='utf-8').splitlines() if l.strip()]) - 1
        if str(rows) != c.group(1):
            print('MISMATCH %s:%d %s row says %s, MANIFEST.tsv has %d' % (name, n, m.group(1), c.group(1), rows))
            bad += 1
        else:
            checked += 1
print('QUEUE_MANIFEST_COUNTS checked=%d bad=%d unchecked=%d' % (checked, bad, unchecked))
sys.exit(1 if bad else 0)
