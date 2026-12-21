#!/usr/bin/env python3
"""implement-token-read-reports-its-failure: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'pieces.js').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-token-key', line(32) == "const TOKEN_KEY$1 = 'middots-sync-token';", 'line 32: %r' % line(32))
check('the-read-is-guarded', line(34) == 'try {' and 'localStorage.getItem(TOKEN_KEY$1)' in line(35), 'lines 34-35: %r %r' % (line(34), line(35)))
check('an-absent-token-answers-empty', line(35).endswith("?? '';"), 'line 35: %r' % line(35))
check('a-read-failure-answers-the-same-empty', line(37) == "return '';", 'line 37: %r' % line(37))
check('the-three-callers', text.count('token$1()') == 3, 'call sites: %d' % text.count('token$1()'))
check('the-delete-path-blames-a-failed-read', line(96) == "if (!t) throw new Error('join a code before deleting');", 'line 96: %r' % line(96))
check('the-private-load-answers-not-joined', line(120) == 'if (!joinedToken) return false;', 'line 120: %r' % line(120))
check('the-midflight-check-compares-the-live-token', 'if (joinedToken !== token$1()' in text, 'line 135 present')
check('the-file-never-writes-the-key', 'setItem' not in text and 'removeItem' not in text, 'setItem %d removeItem %d' % (text.count('setItem'), text.count('removeItem')))
check('no-answer-distinguishes-the-cases', 'tokenReadFailed' not in text, 'tokenReadFailed occurrences: %d' % text.count('tokenReadFailed'))
sys.exit(1 if fails else 0)
