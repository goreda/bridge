#!/usr/bin/env python3
"""none-means-two-things: one absence value answers two different facts."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'ObservationSurface.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
cases = [l.strip() for l in T[12:18] if l.strip().startswith('case ')]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('read-falls-back-to-none', line(111) == 'return values[property] ?? .none', 'line 111: %r' % line(111))
check('first-publish-old-is-none', line(121) == 'let old = values[property] ?? .none', 'line 121: %r' % line(121))
check('enum-has-six-cases', len(cases) == 6, 'cases in :13-:18 = %d' % len(cases))
check('enum-has-one-absence-case', sum(1 for c in cases if c in ('case none', 'case unpublished', 'case absent', 'case unknown', 'case unset')) == 1, 'absence cases: %r' % [c for c in cases if 'none' in c or 'absent' in c or 'unknown' in c or 'unset' in c or 'unpublished' in c])
check('doc-names-none-unavailable', 'unavailable' in ' '.join(T[9:11]), 'lines 10-11')
check('read-documents-the-never-published-fallback', 'never published' in line(107), 'line 107: %r' % line(107))
sys.exit(1 if fails else 0)
