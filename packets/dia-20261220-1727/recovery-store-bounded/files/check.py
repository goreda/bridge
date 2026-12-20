#!/usr/bin/env python3
"""recovery-store-bounded: the recovery store keeps six on disk and three in memory, and drops the oldest.

Usage: check.py <dir holding sync-recovery.js>
"""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
L = (root / 'sync-recovery.js').read_text(encoding='utf-8').split('\n')
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
def at(n): return L[n-1].strip() if len(L) >= n else ''
check('disk-cap-is-six', at(7) == 'const CAP = 6;', 'line 7: %r' % at(7))
check('memory-cap-is-three', at(19) == 'const FALLBACK_CAP = 3;', 'line 19: %r' % at(19))
check('quota-failure-drops-the-oldest', 'Math.min(list.length, CAP)' in at(10), 'line 10: %r' % at(10)[:70])
check('the-newest-is-kept-first', 'list.unshift(' in at(30), 'line 30: %r' % at(30)[:60])
check('a-dropped-entry-is-explicit', at(41).startswith('export function dropRecovery(index)'), 'line 41: %r' % at(41)[:60])
sys.exit(1 if fails else 0)
