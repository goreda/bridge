#!/usr/bin/env python3
"""implement-custody-unread-report: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'app.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('result-is-the-empty-pair', line(300) == 'const c = { local: [], base: [] };', 'line 300: %r' % line(300))
check('per-entry-catch-is-empty', line(306).endswith('catch { }'), 'line 306: %r' % line(306))
check('whole-scan-catch-is-empty', line(308) == '} catch { }', 'line 308: %r' % line(308))
check('result-is-returned-unchanged', line(310) == 'return c;', 'line 310: %r' % line(310))
check('no-unread-count', 'unread' not in ' '.join(line(n) for n in range(299, 312)), 'lines 299-311')
check('sibling-counts-its-own-remainder', 'left.push(p)' in line(324) and 'left.length === 0' in line(327), 'lines 324/327')
check('one-caller-indexes-the-pair', 'loadAdminCustody(scope)[slot]' in line(331), 'line 331: %r' % line(331))
sys.exit(1 if fails else 0)
