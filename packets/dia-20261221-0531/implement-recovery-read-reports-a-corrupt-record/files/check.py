#!/usr/bin/env python3
"""implement-recovery-read-reports-a-corrupt-record: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'sync-recovery.js').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-recovery-key', line(6) == "const KEY = 'middots-recovery';", 'line 6: %r' % line(6))
check('the-read-swallows-a-parse-failure', line(8).startswith('const read = () => { try {') and 'catch { return []; }' in line(8), 'line 8: %r' % line(8))
check('a-non-array-answer-reads-as-empty', 'Array.isArray(value) ? value : []' in line(8), 'line 8: %r' % line(8))
check('the-save-path-reads-before-it-writes', line(29) == 'const list = read();' and line(31) == 'const ok = write(list);', 'lines 29/31: %r %r' % (line(29), line(31)))
check('the-drop-path-reads-before-it-writes', line(41).startswith('export function dropRecovery(index) { const list = read();'), 'line 41: %r' % line(41))
check('the-write-uses-one-key', text.count('localStorage.setItem(KEY') == 1, 'setItem(KEY) calls: %d' % text.count('localStorage.setItem(KEY'))
check('no-answer-distinguishes-the-cases', 'lastRecoveryRead' not in text, 'lastRecoveryRead occurrences: %d' % text.count('lastRecoveryRead'))
sys.exit(1 if fails else 0)
