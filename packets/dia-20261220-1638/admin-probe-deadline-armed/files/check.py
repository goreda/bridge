#!/usr/bin/env python3
"""admin-probe-deadline-armed: the one fetch site that takes a caller's signal does have a deadline.

Usage: check.py <dir holding admin-probe.js and app-caller.txt>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
probe = (root / 'admin-probe.js').read_text(encoding='utf-8').split('\n')
caller = (root / 'app-caller.txt').read_text(encoding='utf-8')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

def at(n): return probe[n - 1].strip() if len(probe) >= n else ''

check('controller-built-per-attempt', at(33) == 'controller = new AbortController();', 'line 33: %r' % at(33))
check('ten-second-abort-armed', at(35) == 'const timeout = schedule(() => active.abort(), 10000);', 'line 35: %r' % at(35))
check('signal-passed-into-the-request', at(37) == 'const response = await request(active.signal);', 'line 37: %r' % at(37))
check('timer-cancelled-in-finally', at(65) == 'cancel(timeout);', 'line 65: %r' % at(65))
check('stop-function-aborts-in-flight', 'controller?.abort()' in at(70), 'line 70: %r' % at(70)[:60])
check('the-caller-passes-the-signal-into-fetch', 'request: signal => fetch(' in caller and 'signal,' in caller, 'app.js:1322-1323 excerpt')
sys.exit(1 if fails else 0)
