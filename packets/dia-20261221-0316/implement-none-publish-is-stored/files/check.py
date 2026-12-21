#!/usr/bin/env python3
"""implement-none-publish-is-stored: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'ObservationSurface.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('doc-states-the-conflation', line(107) == '/// Current value; `.none` when the property was never published.', 'line 107: %r' % line(107))
check('read-returns-none-for-missing', line(111) == 'return values[property] ?? .none', 'line 111: %r' % line(111))
check('publish-defaults-old-to-none', line(121) == 'let old = values[property] ?? .none', 'line 121: %r' % line(121))
check('equal-publish-returns-before-the-store', line(122) == 'guard old != value else {' and line(125) == 'return false', 'lines 122/125')
check('dedup-skip-is-counted', line(123) == 'counters.dedupSkips += 1', 'line 123: %r' % line(123))
check('store-write-after-the-guard', line(127) == 'values[property] = value', 'line 127: %r' % line(127))
check('no-unpublished-case', 'unpublished' not in ' '.join(line(n) for n in range(100, 136)), 'lines 100-135')
check('store-starts-empty', line(100) == 'private var values: [ObservationProperty: ObservationValue] = [:]', 'line 100: %r' % line(100))
check('value-enum-starts-at-none', line(13) == 'case none', 'line 13: %r' % line(13))
sys.exit(1 if fails else 0)
