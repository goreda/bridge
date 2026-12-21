#!/usr/bin/env python3
"""implement-shelf-load-distinguishes-a-missing-archive: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'bridge.js').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-404-answer', line(63) == 'if (r.status === 404) return null;', 'line 63: %r' % line(63))
check('the-other-failures-throw', "throw new Error('shelf unavailable')" in line(64), 'line 64: %r' % line(64))
check('the-two-reads-are-joined', "Promise.all([read('archive'), read('state')])" in line(67), 'line 67: %r' % line(67))
check('the-null-archive-is-an-empty-shelf', 'archive?.pieces ?? []' in line(16), 'line 16: %r' % line(16))
check('the-single-note', "setNote('shelf unavailable')" in line(71), 'line 71: %r' % line(71))
check('the-stale-load-is-dropped-silently', 'if (!active || owner !== token()) return;' in line(68), 'line 68: %r' % line(68))
check('no-answer-distinguishes-the-cases', 'shelfLoadState' not in text, 'shelfLoadState occurrences: %d' % text.count('shelfLoadState'))
sys.exit(1 if fails else 0)
