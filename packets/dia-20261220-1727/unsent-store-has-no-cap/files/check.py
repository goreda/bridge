#!/usr/bin/env python3
"""unsent-store-has-no-cap: every distinct unsent snapshot gets its own key and nothing evicts.

Usage: check.py <dir holding unsent-keep.js>
"""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
src = (root / 'unsent-keep.js').read_text(encoding='utf-8')
L = src.split('\n')
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
def at(n): return L[n-1].strip() if len(L) >= n else ''
check('one-prefix', at(3) == "export const UNSENT_PREFIX = 'middots-unsent-401-';", 'line 3: %r' % at(3))
check('identity-is-exact-bytes', 'body(cur) === text' in at(16), 'line 16: %r' % at(16)[:70])
check('a-new-snapshot-takes-the-next-key', 'let n = keys.length;' in at(18) and 'UNSENT_PREFIX + n' in at(20), 'lines 18 and 20')
check('the-write-is-read-back', 'storage.getItem(key) !== value' in at(22), 'line 22: %r' % at(22)[:70])
check('the-only-removal-undoes-a-failed-write', src.count('removeItem') == 1 and 'readback' in at(22), 'removeItem occurrences=%d' % src.count('removeItem'))
check('no-cap-and-no-eviction', not any(k in src for k in ('MAX', 'CAP', 'slice(-', 'shift()')), 'no cap constant and no eviction call')
sys.exit(1 if fails else 0)
