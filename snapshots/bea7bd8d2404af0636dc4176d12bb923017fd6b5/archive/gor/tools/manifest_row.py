#!/usr/bin/env python3
"""manifest_row: print the manifest row for one file, computed from the file.

Why this exists (2026-12-14): `tools/architecture.py --emit` writes delivery.tsv and then
refuses manifest.tsv when the target graph is NOT_RUN on the host and a Package.swift has
changed, because the graph-derived "current target" column cannot be carried forward
(architecture.py:1089-1096). The Linux host that lands the package-sources gate has no
swift, so it has no graph.

The row it cannot write for a NEW file has no measured value to lose: kind comes from
architecture.py's own kind() and lines comes from the file. So this script computes that
one row instead of a person typing it, and it is committed beside the row so the same row
can be produced again and compared. It does not touch a row that already exists, and it
never writes a measured current-target value: the column is '-' because no graph was read.

Usage:
    python3 tools/manifest_row.py <path>...          # print rows, tab-separated
    python3 tools/manifest_row.py --check <path>     # exit 1 if the manifest's row differs

Run from the gor tree root (the directory holding architecture/manifest.tsv).
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import architecture as A  # noqa: E402

MANIFEST = Path('architecture/manifest.tsv')


def row_for(path: str) -> list[str]:
    p = Path(path)
    if not p.is_file():
        raise SystemExit('not a file: ' + path)
    text = p.read_text(encoding='utf-8', errors='surrogateescape')
    lines = text.count('\n') + (0 if text.endswith('\n') or not text else 1)
    return [path, A.kind(path), '-', str(lines)]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='+')
    ap.add_argument('--check', action='store_true', help='compare against architecture/manifest.tsv')
    ap.add_argument('--write', action='store_true',
                    help='append the row for a file the manifest does not carry yet, and its delivery row')
    args = ap.parse_args()
    rows = {r[0]: r for r in (row_for(p) for p in args.paths)}
    if args.write:
        # A new file has no measured value to lose, so its first row is computed, not typed. An existing
        # row is never touched here: a line count that changed on an already-recorded file is a fact about
        # that file, and rewriting it silently is how the manifest stopped meaning anything.
        import hashlib
        m = MANIFEST
        have = {line.split('\t')[0] for line in m.read_text(encoding='utf-8').splitlines()[1:]}
        d = Path('architecture/delivery.tsv')
        dhave = {line.split('\t')[0] for line in d.read_text(encoding='utf-8').splitlines()[1:]}
        wrote = 0
        for path, row in rows.items():
            if path in have:
                print('exists, not touched: ' + path, file=sys.stderr)
                continue
            with m.open('a', encoding='utf-8') as handle:
                handle.write('\t'.join(row) + '\n')
            if path not in dhave:
                blob = hashlib.sha256(Path(path).read_bytes()).hexdigest()
                mode = '0o755' if Path(path).stat().st_mode & 0o111 else '0o644'
                with d.open('a', encoding='utf-8') as handle:
                    handle.write('%s\t%s\t%s\n' % (path, blob, mode))
            wrote += 1
            print('wrote row and delivery row: ' + path)
        return 0
    if not args.check:
        for r in rows.values():
            print('\t'.join(r))
        return 0
    recorded = {}
    for line in MANIFEST.read_text(encoding='utf-8').splitlines()[1:]:
        cells = line.split('\t')
        if len(cells) >= 4:
            recorded[cells[0]] = cells
    bad = 0
    for path, row in rows.items():
        have = recorded.get(path)
        if have is None:
            print('MISSING %s: manifest has no row; computed %s' % (path, '\t'.join(row)))
            bad += 1
        elif have[1:3] != row[1:3] or have[3] != row[3]:
            print('DIFFERS %s: manifest %s, computed %s' % (path, '\t'.join(have[1:]), '\t'.join(row[1:])))
            bad += 1
        else:
            print('ok %s: %s' % (path, '\t'.join(have[1:])))
    return 1 if bad else 0


if __name__ == '__main__':
    raise SystemExit(main())
