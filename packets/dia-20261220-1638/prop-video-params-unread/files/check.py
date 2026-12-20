#!/usr/bin/env python3
"""prop-video-params-unread: the video-params family is carried and nothing reads it

Usage: check.py <dir holding ObservationSurface.swift and scan.tsv>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
ob = (root / 'ObservationSurface.swift').read_text(encoding='utf-8')
O = ob.split('\n')
scan = {}
for line in (root / 'scan.tsv').read_text(encoding='utf-8').splitlines():
    if not line.strip() or line.startswith('name\t'):
        continue
    name, refs, files = line.split('\t')
    scan[name] = (int(refs), int(files))
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

EXPECT = [('videoParams', 32, 'video-params'), ('dwidth', 35, 'dwidth'), ('dheight', 36, 'dheight')]
for case, line_no, raw in EXPECT:
    got = O[line_no - 1].strip() if len(O) >= line_no else ''
    check('case-%s-at-%d' % (case, line_no), got == 'case %s = "%s"' % (case, raw), 'line %d: %r' % (line_no, got))
cases_on_surface = [l.strip() for l in O[24:45] if l.strip().startswith('case ')]
check('surface-carries-twenty-cases', len(cases_on_surface) == 20, 'cases=%d' % len(cases_on_surface))
for case, line_no, raw in EXPECT:
    refs, files = scan.get(case, (-1, -1))
    check('no-member-reference-to-%s' % case, refs == 0, 'member references=%d in %d files' % (refs, files))
check('scan-covered-the-whole-snapshot', all(v[1] == 146 for v in scan.values()),
      'files searched=%s' % sorted(set(v[1] for v in scan.values())))
sys.exit(1 if fails else 0)
