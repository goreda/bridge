#!/usr/bin/env python3
"""implement-bound-the-unsent-store: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
def load(name):
    first = int((root / ('first_line-' + name)).read_text().strip())
    return (first, (root / name).read_text(encoding='utf-8').split('\n'))
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
f1, U = load('unsent-keep.js')
def u(n): return U[n - f1].strip()
f2, S = load('sync-recovery.js')
def s(n): return S[n - f2].strip()
check('the-store-says-it-has-no-cap', 'No hash, no cap, no eviction' in u(6), 'line 6: %r' % u(6))
check('every-snapshot-gets-its-own-key', 'const key = UNSENT_PREFIX + n' in u(20), 'line 20: %r' % u(20))
check('a-failed-write-removes-only-the-new-key', 'storage.removeItem(key)' in u(22), 'line 22: %r' % u(22))
check('the-sibling-cap-is-six', s(7) == 'const CAP = 6;', 'sync-recovery line 7: %r' % s(7))
check('the-sibling-drops-the-oldest', 'drop the OLDEST entries' in s(10), 'sync-recovery line 10: %r' % s(10))
check('the-sibling-fallback-cap-is-three', s(19) == 'const FALLBACK_CAP = 3;', 'sync-recovery line 19: %r' % s(19))
check('unsent-keys-survive-the-reset', 'k.startsWith(UNSENT_PREFIX)' in u(32), 'line 32: %r' % u(32))
sys.exit(1 if fails else 0)
