#!/usr/bin/env python3
"""parent-message-path-cannot-run: the message listener can never act."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'app.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
body = [l for l in (line(1044), line(1045)) if l]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('handler-declared', line(1043) == 'const onMsg = (e) => {', 'line 1043: %r' % line(1043))
check('guard-ends-in-true', line(1045) == 'if (e.source !== window.parent || !m || true) return;', 'line 1045: %r' % line(1045))
check('handler-body-is-the-guard-alone', len(body) == 2 and body[1].endswith('return;'), 'statements: %r' % body)
check('listener-registered', line(1047) == "window.addEventListener('message', onMsg);", 'line 1047: %r' % line(1047))
check('listener-removed-on-cleanup', line(1051) == "window.removeEventListener('message', onMsg);", 'line 1051: %r' % line(1051))
check('pin-driven-by-resize-and-timers', "addEventListener('resize', pin)" in line(1048) and 'setTimeout(pin' in line(1049), 'lines 1048-1049')
sys.exit(1 if fails else 0)
