#!/usr/bin/env python3
"""Write a receipt's packet-manifest digest from the packet itself, or check that it has one.

Usage:
  tools/write-receipt-digest.py --write [--file RETURNS-IN2TINCT.md] [--card NAME ...]
  tools/write-receipt-digest.py --check [--file RETURNS-IN2TINCT.md]

Why this exists (2026-12-25): every digest in a receipt row was typed by hand, because no emitter
wrote it, and two rows (RETURNS-IN2TINCT.md:81 and :82) were red for exactly that - a packet-backed
receipt that never carried a digest at all. A gate fed by hand is a gate whose input nobody can
regenerate. This tool reads the packet's own MANIFEST.tsv and writes its sha256 into the receipt's
third cell, the cell the gate reads, in the shape the file already uses:

    | `card` | in2 | 2026-12-23 PACKET_MANIFEST sha256=<64hex> | ...

--check is the same rule the gate applies, asked one row at a time: a receipt whose card resolves to a
packet must carry either a labelled MANIFEST digest or the withheld marker
"digest withheld (private packet)". It exits 1 when one does not, so a hand-written row cannot pass by
being forgotten. The baseline is history only: a row it already covers is counted as grandfathered and
printed next to the pass count, and a row added from 2026-12-25 onward gets no exemption at all. What a
backfilled digest proves - and what it does not - is recorded in
docs/bridge/RECEIPT-DIGEST-BACKFILL-2026-12-25.md, and the check's output line names that record.

The digest is never invented: it is hashlib.sha256 of the packet's MANIFEST.tsv, read from
packets/<packet>/MANIFEST.tsv in this tree.
"""
import argparse
import hashlib
import importlib.util
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RECORD = 'docs/bridge/RECEIPT-DIGEST-BACKFILL-2026-12-25.md'


def gate_module():
    """The gate itself, imported, so --check and the gate cannot drift into two rules."""
    spec = importlib.util.spec_from_file_location('crm', ROOT / 'tools' / 'check-receipt-manifests.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod
RECEIPTS = ['RETURNS-1NS.md', 'RETURNS-IN2TINCT.md']
CARD = re.compile(r'^\|\s*`([^`]+)`')
LABELLED = re.compile(r'(?:PACKET_)?MANIFEST[^`|\t]{0,40}?sha256[= ]\s*`?[0-9a-f]{64}', re.I)
WITHHELD = re.compile(r'digest withheld \(private packet\)')


def cells(line):
    parts = line.rstrip('\n').split('|')
    if parts and parts[0].strip() == '':
        parts = parts[1:]
    if parts and parts[-1].strip() == '':
        parts = parts[:-1]
    return parts


def packets_for(card):
    return sorted(str(p) for p in (ROOT / 'packets').glob('*/' + card) if (p / 'MANIFEST.tsv').is_file())


def manifest_digest(packet):
    return hashlib.sha256((ROOT / packet / 'MANIFEST.tsv').read_bytes()).hexdigest()


def rows(path):
    for n, line in enumerate(path.read_text(errors='replace').splitlines(), 1):
        m = CARD.match(line)
        if m and line.count('|') >= 4:
            yield n, line, m.group(1)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--check', action='store_true')
    ap.add_argument('--file', default='RETURNS-IN2TINCT.md')
    ap.add_argument('--card', action='append', default=[])
    a = ap.parse_args(argv)
    if not a.write and not a.check:
        ap.error('choose --write or --check')
    path = ROOT / a.file
    text = path.read_text(errors='replace').splitlines()
    wrote = checked = missing = grandfathered = 0
    gate = gate_module() if a.check else None
    base = gate.baseline() if gate else set()
    problems = []
    for n, line, card in rows(path):
        if a.card and card not in a.card:
            continue
        pkts = packets_for(card)
        if not pkts:
            continue
        checked += 1
        if LABELLED.search(line) or WITHHELD.search(line):
            continue
        missing += 1
        if a.check:
            if gate.line_key(a.file, line) in base:
                grandfathered += 1
                continue
            problems.append('%s:%d %s: packet-backed receipt carries no MANIFEST digest and no withheld marker (packets: %s)'
                            % (a.file, n, card, ', '.join(pkts)))
            continue
        digest = manifest_digest(pkts[-1])
        cs = cells(line)
        if len(cs) < 3:
            problems.append('%s:%d %s: row has fewer than three cells' % (a.file, n, card))
            continue
        cs[2] = cs[2].rstrip() + ' PACKET_MANIFEST sha256=' + digest + ' '
        text[n - 1] = '|' + '|'.join(cs) + '|'
        wrote += 1
        print('WROTE %s:%d %s PACKET_MANIFEST sha256=%s (from %s)' % (a.file, n, card, digest, pkts[-1]))
    if a.write and wrote:
        path.write_text('\n'.join(text) + '\n')
    for p in problems:
        print('RECEIPT_DIGEST_FAIL ' + p)
    print('RECEIPT_DIGEST %s file=%s packet_backed=%d missing=%d wrote=%d grandfathered=%d record=%s'
          % ('RED' if problems else 'OK', a.file, checked, missing, wrote, grandfathered, RECORD))
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
