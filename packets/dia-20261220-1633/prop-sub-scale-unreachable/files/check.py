#!/usr/bin/env python3
"""prop-sub-scale-unreachable: does mpv's sub-scale have a read path?

The scale semantic exists in the typography module and the observation surface carries twenty property
cases. This checker asks whether the two meet: whether a `sub-scale` case exists on the surface, and whether
anything calls the scale semantic that does exist.

Usage: check.py <dir holding SubtitleTypography.swift and ObservationSurface.swift>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
st = (root / 'SubtitleTypography.swift').read_text(encoding='utf-8')
ob = (root / 'ObservationSurface.swift').read_text(encoding='utf-8')
L = st.split('\n')
O = ob.split('\n')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

check('adjustedScale-defined-at-20',
      len(L) > 19 and L[19].strip().startswith('public static func adjustedScale('),
      'line 20: %r' % (L[19].strip()[:58] if len(L) > 19 else ''))
check('adjustedScale-has-no-caller', st.count('adjustedScale') == 1,
      'occurrences=%d (the definition only)' % st.count('adjustedScale'))
check('scale-bounds-are-typed-refusals',
      'minScale = 0.1' in st and 'maxScale = 10.0' in st and 'guard target.isFinite' in st,
      'min 0.1, max 10.0, nil on out-of-range')
cases = [l.strip() for l in O[24:45] if l.strip().startswith('case ')]
check('surface-carries-twenty-cases', len(cases) == 20, 'cases=%d' % len(cases))
check('no-sub-scale-case', '"sub-scale"' not in ob, 'string literal "sub-scale" in the surface: %s' % ('"sub-scale"' in ob))
check('no-sub-scale-name-on-the-surface',
      not any('sub' in c.lower() for c in cases),
      'cases naming a subtitle property: %s' % [c for c in cases if 'sub' in c.lower()])
sys.exit(1 if fails else 0)
