#!/usr/bin/env python3
"""prop-audio-cases-unpublished: the audio cases are carried and the audio state never publishes them.

Usage: check.py <dir holding ObservationSurface.swift, EmbeddedVolumeState.swift and scan.tsv>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
ob = (root / 'ObservationSurface.swift').read_text(encoding='utf-8')
O = ob.split('\n')
ev = (root / 'EmbeddedVolumeState.swift').read_text(encoding='utf-8')
scan = {}
for line in (root / 'scan.tsv').read_text(encoding='utf-8').splitlines():
    if not line.strip() or line.startswith('name\t'):
        continue
    n, refs, files = line.split('\t')
    scan[n] = (int(refs), int(files))
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

EXPECT = [('volume', 42, 'volume'), ('mute', 43, 'mute'), ('sid', 44, 'sid')]
for case, ln, raw in EXPECT:
    got = O[ln - 1].strip()
    check('case-%s-at-%d' % (case, ln), got == 'case %s = "%s"' % (case, raw), 'line %d: %r' % (ln, got))
check('surface-carries-twenty-cases', len([l for l in O[24:45] if l.strip().startswith('case ')]) == 20, 'cases counted in :25-:44')
for case, ln, raw in EXPECT:
    refs, files = scan.get(case, (-1, -1))
    check('no-member-reference-to-%s' % case, refs == 0, 'member references=%d in %d files' % (refs, files))
check('scan-covered-the-whole-snapshot', all(v[1] == 146 for v in scan.values()), 'files searched=%s' % sorted(set(v[1] for v in scan.values())))
check('the-audio-state-never-publishes', 'publish(' not in ev, 'publish( occurrences in EmbeddedVolumeState.swift: %d' % ev.count('publish('))
check('the-audio-state-does-not-name-the-surface', 'ObservationProperty' not in ev, 'ObservationProperty occurrences: %d' % ev.count('ObservationProperty'))
sys.exit(1 if fails else 0)
