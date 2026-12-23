#!/usr/bin/env python3
"""Count private product coordinates written into the bridge's own desk records.

The bridge is public and its desk records are a work list, not an archive: a line says whose card it is, which tree it
targets and what state it is in. It does not say which file the private tree grew, which revision it was cut against, or
what the file's bytes hash to (main, 2026-12-24).

This gate COUNTS. It prints one line per hit and a totals line, and exits 0. It does not fail the run: the day it was
written the nine-record set carried about 1350 hits, and turning that red would stop every delivery for a migration that
is its own piece of work. It is here so the size of the class is visible on every precut until the migration lands.

Exempt: the bridge's own packet stamps and packet pins under `packets/` - `packets/dia-20261217-1620/in2-226-r2` is a
pointer to a bridge directory, not a coordinate of the private tree.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILES = [
    'docs/DISPATCH.tsv',
    'QUEUE-1NS.md',
    'QUEUE-IN2TINCT.md',
    'QUEUE-1NSTINCT.md',
    'QUEUE.md',
    'RETURNS-1NS.md',
    'RETURNS-IN2TINCT.md',
    'LAB-BOARD.md',
    'INBOX-1NS.md',
    'INBOX-IN2TINCT.md',
]

HEX = re.compile(r'(?<![0-9a-f])[0-9a-f]{7,40}(?![0-9a-f])')
PRODUCT_FILE = re.compile(r'\b[A-Za-z][\w-]*\.(?:swift|mjs|mts|kt|java|mm|cpp|cc)\b')
FILE_LINE = re.compile(r'\b[\w.-]+\.(?:swift|mjs|mts)\s*:\d+')
SOURCES_PATH = re.compile(r'\bSources/[\w./-]+')
PACKET = re.compile(r'packets/[\w./-]+')
PACKET_STAMP = re.compile(r'dia-\d{8}-\d{4}')
# Columns of docs/DISPATCH.tsv that are bridge bookkeeping (commits, stamps, owners) rather than a written claim.
TSV_PROSE = {5, 6, 7}  # status, verdict_source, return_kind


def masked(line):
    """The line with every `packets/...` path and packet stamp blanked, so bridge pointers are not counted."""
    return PACKET_STAMP.sub(lambda m: ' ' * len(m.group(0)), PACKET.sub(lambda m: ' ' * len(m.group(0)), line))


def scan_text(name, line):
    """A .tsv row is bookkeeping; only its prose columns can carry a coordinate. A .md line is prose throughout."""
    if not name.endswith('.tsv'):
        return line
    cells = line.split('\t')
    return ' '.join(c for n, c in enumerate(cells) if n in TSV_PROSE)


def hits(line):
    m = masked(line)
    return {
        'product_sha': HEX.findall(m),
        'product_file': PRODUCT_FILE.findall(m),
        'file_line': FILE_LINE.findall(m),
        'sources_path': SOURCES_PATH.findall(m),
    }


def main():
    totals = {'product_sha': 0, 'product_file': 0, 'file_line': 0, 'sources_path': 0}
    red_lines = 0
    for name in FILES:
        path = ROOT / name
        if not path.is_file():
            continue
        for n, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            h = hits(scan_text(name, line))
            if not any(h.values()):
                continue
            red_lines += 1
            found = ', '.join('%s=%d' % (k, len(v)) for k, v in h.items() if v)
            print('PUBLIC_COORDINATES %s:%d %s' % (name, n, found))
            for k, v in h.items():
                totals[k] += len(v)
    print('PUBLIC_COORDINATES_TOTALS lines=%d product_sha=%d product_file=%d file_line=%d sources_path=%d files=%d'
          % (red_lines, totals['product_sha'], totals['product_file'], totals['file_line'],
             totals['sources_path'], len(FILES)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
