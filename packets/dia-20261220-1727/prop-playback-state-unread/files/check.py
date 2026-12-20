#!/usr/bin/env python3
"""prop-playback-state-unread: the cases are carried on the surface and nothing reads them.

Usage: check.py <dir holding ObservationSurface.swift and scan.tsv>
"""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
O = (root / 'ObservationSurface.swift').read_text(encoding='utf-8').split('\n')
scan = {}
for line in (root / 'scan.tsv').read_text(encoding='utf-8').splitlines():
    if not line.strip() or line.startswith('name\t'): continue
    n, refs, files = line.split('\t'); scan[n] = (int(refs), int(files))
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
EXPECT = [('timePos', 25, 'time-pos'), ('eofReached', 28, 'eof-reached')]
for case, ln, raw in EXPECT:
    check('case-%s-at-%d' % (case, ln), O[ln-1].strip() == 'case %s = "%s"' % (case, raw), 'line %d: %r' % (ln, O[ln-1].strip()))
check('surface-carries-twenty-cases', len([l for l in O[24:45] if l.strip().startswith('case ')]) == 20, 'cases in :25-:44')
for case, ln, raw in EXPECT:
    refs, files = scan.get(case, (-1, -1))
    check('no-member-reference-to-%s' % case, refs == 0, 'member references=%d in %d files' % (refs, files))
check('scan-covered-the-whole-snapshot', all(v[1] == 146 for v in scan.values()), 'files searched=%s' % sorted(set(v[1] for v in scan.values())))
sys.exit(1 if fails else 0)
