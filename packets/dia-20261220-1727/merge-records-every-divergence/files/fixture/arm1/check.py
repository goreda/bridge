#!/usr/bin/env python3
"""merge-records-every-divergence: five divergence sites, five recorded conflicts, three kinds.

Usage: check.py <dir holding state-merge.js>
"""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
src = (root / 'state-merge.js').read_text(encoding='utf-8')
L = src.split('\n')
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
pushes = [i + 1 for i, l in enumerate(L) if 'conflicts.push(' in l]
check('five-conflict-sites', pushes == [57, 74, 78, 203, 207], 'sites=%s' % pushes)
kinds = sorted({l.split("kind: '")[1].split("'")[0] for l in L if "kind: '" in l})
check('three-kinds', kinds == ['local-removed-remote-edited', 'remote-removed-local-edited', 'same-version-edited'], 'kinds=%s' % kinds)
check('the-edit-is-kept-at-every-site', all(('versions.push(' in L[n-1] or 'pieces.push(' in L[n-1] or 'keptAs' in L[n-1]) for n in pushes), 'each site keeps the edit on the same line as the conflict')
check('the-header-states-the-rule', 'Nothing is dropped silently' in src, 'the module header states the rule')
sys.exit(1 if fails else 0)
