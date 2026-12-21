#!/usr/bin/env python3
"""implement-share-url-memory-read: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'share-ops.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-map-key', line(77) == "const URL_MEMORY_KEY = 'middots-share-urls-v1';", 'line 77: %r' % line(77))
check('the-read-parses-without-a-guard', line(80) == 'const m = JSON.parse(localStorage.getItem(URL_MEMORY_KEY));', 'line 80: %r' % line(80))
check('a-failed-read-answers-empty', line(82) == '} catch { return {}; }', 'line 82: %r' % line(82))
check('the-write-replaces-the-whole-map', line(88) == 'localStorage.setItem(URL_MEMORY_KEY, JSON.stringify(m));', 'line 88: %r' % line(88))
check('a-failed-write-is-swallowed', 're-copy is lost' in line(89), 'line 89: %r' % line(89))
check('recall-reads-through-the-same-map', 'readUrlMemory()[id]' in line(92), 'line 92: %r' % line(92))
check('forget-rewrites-the-whole-map', line(100) == 'localStorage.setItem(URL_MEMORY_KEY, JSON.stringify(m));', 'line 100: %r' % line(100))
check('no-unreadable-state-in-the-read', 'unreadable' not in ' '.join(line(n) for n in range(78, 103)), 'lines 78-102')
sys.exit(1 if fails else 0)
