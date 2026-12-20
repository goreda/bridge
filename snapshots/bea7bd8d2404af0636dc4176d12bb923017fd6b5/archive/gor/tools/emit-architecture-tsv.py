#!/usr/bin/env python3
"""Emit the vendored-gorav and provider-marker rows of architecture/manifest.tsv
and architecture/delivery.tsv from the working tree.

Why: a vendor refresh (archive/gor/Packages/gorav) or a provider-marker re-pin
changes file bytes, and the two architecture tsvs went stale behind it three
times (team 2 note, 2026-12-10). Run this in the same commit as the change:
the git-hooks/pre-commit shim calls it with --pre-commit.

Row sets (canonical, as of the 0c9d17fa emit):
  manifest.tsv:  every file under Packages/gorav/ (path, kind, current target,
                 lines). kind kept for known paths; new paths: .swift -> swift,
                 everything else -> generated.
  delivery.tsv:  gorav rows only where the manifest kind is not 'generated'
                 (the deliverable set: .swift, script .py, vendor .lua),
                 as path, sha256, mode.
  Row order is sorted by path (a vendor refresh previously appended new rows
  at the end, which read as stale rows; team 2 note 2026-12-10).
  Both tsvs also carry ffmpeg-provider.lock and
  Tests/Structure/provider-marker-test.py rows.

Modes:
  --pre-commit   run only when staged paths touch the watched set; then stage
                 the tsvs (never blocks the commit)
  (no args)      run unconditionally against the working tree
"""
import hashlib
import pathlib
import subprocess
import sys

WATCH_FILES = ('ffmpeg-provider.lock', 'Tests/Structure/provider-marker-test.py')
GORAV_PREFIX = 'Packages/gorav/'


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load(path):
    lines = path.read_text().splitlines()
    rows, order = {}, []
    for line in lines[1:]:
        parts = line.split('\t')
        rows[parts[0]] = parts
        order.append(parts[0])
    return lines[0], rows, order


def save(path, header, rows, order):
    text = '\n'.join([header] + ['\t'.join(rows[r]) for r in order]) + '\n'
    if text != path.read_text():
        path.write_text(text)
        return True
    return False


def emit(root):
    gor = root / 'archive/gor'
    gorav = sorted(str(f.relative_to(gor)) for f in (gor / 'Packages/gorav').rglob('*')
                   if f.is_file() and not f.is_symlink())
    watch = [w for w in WATCH_FILES if (gor / w).is_file()]
    changed = []

    # manifest.tsv: every gorav file + watch files
    mp = gor / 'architecture/manifest.tsv'
    header, rows, order = load(mp)
    for rel in gorav + watch:
        f = gor / rel
        kind = rows[rel][1] if rel in rows else ('swift' if f.suffix == '.swift' else 'generated')
        target = rows[rel][2] if rel in rows and len(rows[rel]) > 2 else '-'
        rows[rel] = [rel, kind, target, str(len(f.read_text().splitlines()))]
        if rel not in order:
            order.append(rel)
    for rel in [r for r in list(rows) if r.startswith(GORAV_PREFIX) and r not in gorav]:
        del rows[rel]
        order.remove(rel)
    order = sorted(rows)
    if save(mp, header, rows, order):
        changed.append('architecture/manifest.tsv')
    kinds = {r: rows[r][1] for r in rows}

    # delivery.tsv: non-generated gorav files + watch files
    dp = gor / 'architecture/delivery.tsv'
    header, rows, order = load(dp)
    keep = [r for r in gorav if kinds.get(r) != 'generated']
    for rel in keep + watch:
        f = gor / rel
        rows[rel] = [rel, sha256(f), oct(f.stat().st_mode & 0o777)]
        if rel not in order:
            order.append(rel)
    for rel in [r for r in list(rows) if r.startswith(GORAV_PREFIX) and r not in keep]:
        del rows[rel]
        order.remove(rel)
    order = sorted(rows)
    if save(dp, header, rows, order):
        changed.append('architecture/delivery.tsv')
    return changed


def main():
    root = pathlib.Path(subprocess.run(
        ['git', 'rev-parse', '--show-toplevel'], capture_output=True, text=True, check=True).stdout.strip())
    pre = '--pre-commit' in sys.argv
    if pre:
        staged = subprocess.run(['git', 'diff', '--cached', '--name-only'],
                                capture_output=True, text=True, check=True).stdout.split()
        if not any(p.startswith('archive/gor/' + GORAV_PREFIX) or p in ('archive/gor/' + w for w in WATCH_FILES)
                   for p in staged):
            return
    changed = emit(root)
    if changed and pre:
        subprocess.run(['git', 'add'] + ['archive/gor/' + c for c in changed], cwd=root, check=True)
    print('emit-architecture-tsv:', ', '.join(changed) if changed else 'up to date')


if __name__ == '__main__':
    main()
