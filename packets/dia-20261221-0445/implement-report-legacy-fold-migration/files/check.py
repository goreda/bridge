#!/usr/bin/env python3
"""implement-report-legacy-fold-migration: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'ui-presets.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-legacy-key', "'middots-admin-folds'" in line(12), 'line 12: %r' % line(12))
check('a-read-failure-answers-next', line(12).endswith('catch { return next; }'), 'line 12: %r' % line(12))
check('an-absent-key-answers-the-same', line(13) == 'if (raw == null) return next;', 'line 13: %r' % line(13))
check('a-parse-failure-answers-next', line(15) == 'try { legacy = JSON.parse(raw); } catch { return next; }', 'line 15: %r' % line(15))
check('the-migration-flag-is-set-only-on-success', line(25) == 'next.admin.legacyFoldsMigrated = true;', 'line 25: %r' % line(25))
check('the-old-key-is-never-written', 'setItem' not in '\n'.join(T), 'setItem occurrences: %d' % '\n'.join(T).count('setItem'))
check('the-allowed-folds', "'shelf', 'logo', 'code', 'mailing', 'changes', 'history'" in line(17), 'line 17: %r' % line(17))
check('no-answer-distinguishes-the-cases', 'unreadable' not in '\n'.join(T), 'lines 8-27')
sys.exit(1 if fails else 0)
