#!/usr/bin/env python3
"""mail-failure-has-no-outcome-line: what the log says when the mail service is down.

Usage: check.py <dir holding magic-link-routes.mjs>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
src = (root / 'magic-link-routes.mjs').read_text(encoding='utf-8')
L = src.split('\n')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

def at(n): return L[n - 1] if 0 < n <= len(L) else ''

check('mail-transport-defined-at-79', at(79).startswith('async function mail(env, path, body) {'), 'line 79: %r' % at(79)[:50])
check('a-non-ok-answer-throws-at-81',
      at(81).strip() == "if (!r.ok) throw new Error('mail unavailable');",
      'line 81: %r' % at(81).strip())
sites = [i + 1 for i, l in enumerate(L) if 'deliveryOutcomeLine(' in l and not l.startswith('export function')]
check('one-outcome-line-call-site', sites == [127], 'call sites=%s' % sites)
check('the-outcome-line-covers-a-rejected-reservation',
      'outcome.accepted !== true' in at(127),
      'line 127: %r' % at(127).strip()[:70])
mailcalls = [i + 1 for i, l in enumerate(L) if 'mail(env,' in l and 'async function mail(' not in l]
check('seven-transport-call-sites', mailcalls == [119, 159, 226, 240, 288, 325, 358], 'sites=%s' % mailcalls)
check('the-transport-itself-writes-no-outcome-line',
      'deliveryOutcomeLine' not in src.split('async function mail(env, path, body) {')[1].split('\n}\n')[0],
      'no outcome line inside mail() at :79-:83')
check('the-throw-is-not-caught-inside-mail', 'catch' not in at(80) and 'catch' not in at(81) and 'catch' not in at(82),
      'no catch at :80-:82')
sys.exit(1 if fails else 0)
