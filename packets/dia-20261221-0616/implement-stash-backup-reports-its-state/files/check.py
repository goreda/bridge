#!/usr/bin/env python3
"""implement-stash-backup-reports-its-state: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'admin-shared.js').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-backups-key', line(16) == "const SRC_BACKUPS_KEY = 'middots-src-backups';", 'line 16: %r' % line(16))
check('the-stash-is-one-arrow', line(17) == 'const stashBackup = (entry) => {', 'line 17: %r' % line(17))
check('the-read-is-inside-the-outer-try', 'JSON.parse(localStorage.getItem(SRC_BACKUPS_KEY)' in line(19), 'line 19: %r' % line(19))
check('the-depth-cap-is-three', line(21) == 'while (all.length > 3) all.pop();', 'line 21: %r' % line(21))
check('the-degraded-retry-writes-again', 'all.splice(1)' in line(25) and 'catch { }' in line(26), 'lines 25-26: %r %r' % (line(25), line(26)))
check('the-outer-catch-swallows', line(28) == '} catch { }', 'line 28: %r' % line(28))
check('the-function-answers-nothing', not any('return' in T[i] for i in range(16, 29)), 'lines 17-29 hold no return')
check('no-answer-distinguishes-the-cases', 'stashBackupState' not in text, 'stashBackupState occurrences: %d' % text.count('stashBackupState'))
sys.exit(1 if fails else 0)
