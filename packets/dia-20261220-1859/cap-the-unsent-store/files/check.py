#!/usr/bin/env python3
"""cap-the-unsent-store: the gap the change must close."""
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'unsent-keep.js').read_text(encoding='utf-8')
lines = T.split('\n')
def line(n): return lines[n-1].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('identity-is-exact-bytes', 'JSON.stringify({ ...snap, at: 0 })' in line(7), 'line 7: %r' % line(7))
check('one-key-per-distinct-snapshot', 'UNSENT_PREFIX + n' in line(20), 'line 20: %r' % line(20))
check('no-cap-constant', not re.search(r'(CAP|LIMIT|MAX)\b', T), 'cap-like identifiers')
check('no-eviction-loop', T.count('removeItem') == 1, 'removeItem occurrences: %d' % T.count('removeItem'))
check('rollback-still-removes-a-failed-write', 'removeItem(key)' in line(22), 'line 22: %r' % line(22))
check('reset-keeps-unsent-keys', 'startsWith(UNSENT_PREFIX)' in line(32), 'line 32: %r' % line(32))
check('result-shape-is-three-fields', "kept: 'new'" in T and "kept: 'same'" in T and 'reason' in T, 'result shapes')
sys.exit(1 if fails else 0)
