#!/usr/bin/env python3
"""mailing-default-switches-on-storage-failure: two different fallbacks, no note."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'admin.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
window = ' '.join(line(n) for n in range(510, 521))
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('selection-is-a-state-initialiser', line(516).startswith('const [chosenMailing, setChosenMailing] = reactExports.useState('), 'line 516: %r' % line(516)[:90])
check('normal-fallback-is-preview', "|| 'preview'" in line(516), 'line 516')
check('failure-fallback-is-another-document', "catch { return 'copy'; }" in line(516), 'line 516')
check('both-fallbacks-in-one-statement', line(516).count('return') == 2, 'returns on line 516')
check('no-note-on-the-switch', 'showNote(' not in window and 'setNote(' not in window, 'lines 510-520')
check('value-is-the-chosen-document', 'setChosenMailing' in line(516), 'line 516')
sys.exit(1 if fails else 0)
