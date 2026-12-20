#!/usr/bin/env python3
"""one-import-token-differs: one of the versioned import specifiers carries a different build token.

Usage: check.py <dir holding app.js, tokens.tsv and conflict-banner.js>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
app = (root / 'app.js').read_text(encoding='utf-8')
rows = [l.split('\t') for l in (root / 'tokens.tsv').read_text(encoding='utf-8').splitlines() if l.strip()][1:]
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

tokens = {}
for line, spec, tok in rows:
    tokens.setdefault(tok, []).append((int(line), spec))
check('forty-five-versioned-specifiers', len(rows) == 45, 'rows=%d' % len(rows))
check('two-tokens-in-use', len(tokens) == 2, 'tokens=%s' % {k: len(v) for k, v in tokens.items()})
major = max(tokens.items(), key=lambda kv: len(kv[1]))
minor = [kv for kv in tokens.items() if kv[0] != major[0]]
check('the-shared-token-covers-forty-four', len(major[1]) == 44, 'token %s covers %d' % (major[0], len(major[1])))
check('the-odd-one-is-app-js-12', len(minor) == 1 and minor[0][1] == [(12, './conflict-banner.js')],
      'odd token: %r' % (minor[0] if minor else None,))
check('app-js-12-really-carries-it',
      "from './conflict-banner.js?v=%s'" % (minor[0][0] if minor else '') in app.split('\n')[11],
      'line 12: %r' % app.split('\n')[11][:80])
check('tokens-match-the-file', all(("?v=%s'" % tok) in app.split('\n')[int(line) - 1] for line, spec, tok in rows), 'every tokens.tsv row re-read against app.js')
check('the-odd-target-exists', (root / 'conflict-banner.js').is_file(), 'conflict-banner.js shipped: %s' % (root / 'conflict-banner.js').is_file())
sys.exit(1 if fails else 0)
