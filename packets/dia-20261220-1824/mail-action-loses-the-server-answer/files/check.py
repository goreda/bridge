#!/usr/bin/env python3
"""mail-action-loses-the-server-answer: an unparseable answer reads as no answer."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'sync.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('call-is-awaited', line(265).startswith('const r=await call('), 'line 265: %r' % line(265))
check('parse-is-unguarded', line(266) == 'const body=await r.json();', 'line 266: %r' % line(266))
check('catch-returns-no-answer', "'the sync service did not answer'" in line(268), 'line 268: %r' % line(268))
check('status-is-not-in-the-answer', 'r.status' not in line(268), 'line 268')
check('sibling-guards-the-same-parse', "await r.json().catch(()=>({}))" in line(275), 'line 275: %r' % line(275))
check('sibling-checks-ok', 'if(!r.ok)' in line(276), 'line 276: %r' % line(276))
sys.exit(1 if fails else 0)
