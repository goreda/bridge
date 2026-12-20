#!/usr/bin/env python3
"""wipe-loop-aborts-on-throw: one throwing removal ends the wipe."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'app.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
body = [line(n) for n in range(2141, 2146)]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('loop-over-every-key', line(2142) == 'for (const k of Object.keys(localStorage))', 'line 2142: %r' % line(2142))
check('one-try-wraps-the-loop', line(2141) == 'try {' and line(2144) == '} catch {', 'lines 2141/2144: %r / %r' % (line(2141), line(2144)))
check('catch-is-empty', line(2145) == '}', 'line 2145: %r' % line(2145))
check('no-per-key-guard', 'try' not in line(2143), 'line 2143: %r' % line(2143))
check('no-tally-of-what-was-removed', not any('++' in l or '.push(' in l for l in body), 'lines 2141-2145')
check('reload-follows-the-loop', 'forgetAllFonts().finally' in line(2146) and 'location.replace(' in line(2147), 'lines 2146-2147')
sys.exit(1 if fails else 0)
