#!/usr/bin/env python3
"""fetch-without-deadline: which of the slice's network calls can wait forever?

Usage: check.py <dir holding app.js and sync.js>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
app = (root / 'app.js').read_text(encoding='utf-8').split('\n')
syn = (root / 'sync.js').read_text(encoding='utf-8').split('\n')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

def sites(lines):
    return [i + 1 for i, l in enumerate(lines) if 'fetch(' in l and 'function' not in l]

check('seven-fetch-sites', sites(app) + sites(syn) == [1292, 1322, 2333, 214, 265, 353, 375],
      'app.js=%s sync.js=%s' % (sites(app), sites(syn)))
check('one-abort-controller-in-the-slice',
      sum(l.count('new AbortController()') for l in syn) == 1 and syn[544].strip() == 'const controller = new AbortController();',
      'sync.js:545 %r' % syn[544].strip())
check('the-deadline-is-five-seconds',
      'controller.abort(), 5000' in syn[545],
      'sync.js:546 %r' % syn[545].strip()[:60])
check('the-signal-reaches-the-one-call-that-has-a-deadline',
      'signal: controller.signal' in syn[547],
      'sync.js:548 %r' % syn[547].strip()[:60])
carry = []
for ln in (1292, 1322, 2333):
    if 'signal' in app[ln - 1] or (ln < len(app) and 'signal' in app[ln]):
        carry.append(('app.js', ln))
if '...init' in syn[214]:
    carry.append(('sync.js', 214))
for ln in (265, 353, 375):
    if 'signal' in syn[ln - 1]:
        carry.append(('sync.js', ln))
check('only-two-sites-can-carry-a-signal', carry == [('app.js', 1292), ('sync.js', 214)],
      'sites with a signal: %s' % carry)
check('five-sites-carry-none', not any(c[0] == 'sync.js' and c[1] in (265, 353, 375) for c in carry)
      and ('app.js', 1322) not in carry and ('app.js', 2333) not in carry,
      'no signal at app.js:1322, app.js:2333, sync.js:265, sync.js:353, sync.js:375')
check('the-caller-that-supplies-the-signal-is-not-in-the-slice',
      any("from './admin-probe.js" in l for l in app) and not (root / 'admin-probe.js').exists(),
      'app.js imports admin-probe.js and the slice does not carry it')
sys.exit(1 if fails else 0)
