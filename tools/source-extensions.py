#!/usr/bin/env python3
"""Which extensions this tree actually carries code in, derived from the tree, not guessed per gate.

Measured 2026-12-31: three gates each carried their own extension list, all three guessed the product's languages
separately, and all three guessed wrong. `.cpp`, `.hpp` and `.glsl` - the product's own languages - were in none of them,
so 72 files and 583,849 bytes of product source sat in this public tree with no gate naming them. The lesson is not "add
.cpp": it is that a list a gate keeps for itself is a guess, and a guess drifts.

This derives the list from the tree: for every extension the tracked files carry, it counts the files and asks the
content classifier what they are. The result is written to tools/source-extensions.tsv and gates read that file, so the
next language the tree gains shows up as a row nobody typed.

Usage:
  tools/source-extensions.py --derive     rewrite tools/source-extensions.tsv from the tree
  tools/source-extensions.py --check      compare the file to the tree; rc=1 when a code extension is missing from it
"""
from __future__ import annotations

import collections
import importlib.util
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'tools' / 'source-extensions.tsv'
_spec = importlib.util.spec_from_file_location('classify_source', str(ROOT / 'tools' / 'classify-source.py'))
_cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_cs)
HEAD_BYTES = 65536


def tracked():
    p = subprocess.run(['git', '-C', str(ROOT), 'ls-files', '-z'], capture_output=True, text=True)
    return [x for x in p.stdout.split('\0') if x]


def derive():
    stats = collections.defaultdict(lambda: {'files': 0, 'code': 0, 'unknown': 0})
    for rel in tracked():
        ext = os.path.splitext(rel)[1].lower() or '(none)'
        s = stats[ext]
        s['files'] += 1
        try:
            with open(ROOT / rel, 'rb') as fh:
                blob = fh.read(HEAD_BYTES)
        except OSError:
            continue
        decision, _fam, _ev = _cs.classify_bytes(blob)
        if decision == 'code':
            s['code'] += 1
        elif decision == 'unknown':
            s['unknown'] += 1
    rows = []
    for ext, s in stats.items():
        # An extension is a CODE extension when most of the files carrying it are code by content. The threshold is
        # stated here so a reader can argue with it: half is a tie and a tie is not evidence.
        verdict = 'code' if s['files'] and s['code'] * 2 > s['files'] else ('unknown' if s['unknown'] * 2 > s['files'] else 'data')
        rows.append((ext, s['files'], s['code'], s['unknown'], verdict))
    rows.sort(key=lambda r: (-r[2], r[0]))
    return rows


def write(rows):
    with open(OUT, 'w', encoding='utf-8') as fh:
        fh.write('# derived from the tree by tools/source-extensions.py --derive; do not hand-edit\n')
        fh.write('# extension\tfiles\tcode_files\tunknown_files\tverdict\n')
        for ext, files, code, unknown, verdict in rows:
            fh.write('%s\t%d\t%d\t%d\t%s\n' % (ext, files, code, unknown, verdict))
    code_exts = [r[0] for r in rows if r[4] == 'code']
    print('SOURCE_EXTENSIONS_WRITTEN path=%s rows=%d code_exts=%d files=%d'
          % (OUT.relative_to(ROOT), len(rows), len(code_exts), sum(r[1] for r in rows)))
    print('SOURCE_EXTENSIONS_CODE %s' % ' '.join(sorted(code_exts)))


def check():
    if not OUT.is_file():
        print('SOURCE_EXTENSIONS_MISSING %s has not been derived; run --derive' % OUT.relative_to(ROOT))
        return 1
    have = {}
    for line in OUT.read_text(encoding='utf-8').split('\n'):
        if not line or line.startswith('#'):
            continue
        parts = line.split('\t')
        if len(parts) >= 5:
            have[parts[0]] = parts[4]
    rows = derive()
    missing = [r[0] for r in rows if r[4] == 'code' and have.get(r[0]) != 'code']
    gone = [e for e in have if e not in {r[0] for r in rows}]
    print('SOURCE_EXTENSIONS_CHECK code_in_tree=%d code_in_file=%d missing=%d gone=%d'
          % (sum(1 for r in rows if r[4] == 'code'), sum(1 for v in have.values() if v == 'code'), len(missing), len(gone)))
    if missing:
        print('SOURCE_EXTENSIONS_DRIFT %s - the tree carries code in these and the file does not say so; a gate reading '
              'the file would be blind to them' % ' '.join(sorted(missing)[:12]))
    if missing or gone:
        return 1
    print('SOURCE_EXTENSIONS_OK the file matches the tree')
    return 0


if __name__ == '__main__':
    if '--derive' in sys.argv:
        write(derive())
        sys.exit(0)
    if '--check' in sys.argv:
        sys.exit(check())
    print('usage: source-extensions.py --derive | --check')
    sys.exit(2)
