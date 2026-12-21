#!/usr/bin/env python3
"""implement-report-unsaved-mailing-layout: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'admin-mailing.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-layout-key', line(22) == "const KEY = 'middots-admin-mailing';", 'line 22: %r' % line(22))
check('the-read-answers-empty-on-failure', line(27) == "const load = () => { try { return JSON.parse(localStorage.getItem(KEY) || '{}'); } catch { return {}; } };", 'line 27: %r' % line(27))
check('the-problem-state-exists', line(86) == "const [problem, setProblem] = reactExports.useState('');", 'line 86: %r' % line(86))
check('the-save-writes-the-whole-layout', 'localStorage.setItem(KEY, JSON.stringify(' in line(107), 'line 107: %r' % line(107))
check('the-save-failure-is-swallowed', '} catch { } }' in line(107), 'line 107: %r' % line(107))
check('the-save-effect-lists-every-field', '[kind, variant, text, textWidth, horizon, logo, logoX, logoY, mailW, mailH]);' in line(107), 'line 107 deps')
check('the-problem-is-shown-as-a-status', "role: 'status'" in line(154) and 'problem &&' in line(154), 'line 154: %r' % line(154))
sys.exit(1 if fails else 0)
