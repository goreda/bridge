#!/usr/bin/env python3
"""prop-override-policy-no-caller: the override policy reaches the plan and no product site sets it.

Usage: check.py <dir holding SubtitleController.swift, SubtitleSidecarSession.swift and SubtitlePlan.swift>
Exit 0 only if every CHECK passes.
"""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
ctl = (root / 'SubtitleController.swift').read_text(encoding='utf-8').split('\n')
ses = (root / 'SubtitleSidecarSession.swift').read_text(encoding='utf-8').split('\n')
pln = (root / 'SubtitlePlan.swift').read_text(encoding='utf-8')
fails = 0

def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))

def at(L, n): return L[n - 1].strip() if len(L) >= n else ''

check('policy-declared-at-41', at(ctl, 41).startswith('public let overridePolicy: SubtitleOverridePolicy?'), 'line 41: %r' % at(ctl, 41)[:60])
check('policy-is-an-init-parameter', 'overridePolicy: SubtitleOverridePolicy? = nil' in at(ctl, 43), 'line 43: %r' % at(ctl, 43)[:60])
check('policy-feeds-the-content-id-twice',
      'overridePolicy: overridePolicy' in at(ctl, 50) and 'overridePolicy: overridePolicy' in at(ctl, 57),
      'lines 50 and 57')
check('policy-feeds-the-plan-text', 'feedOptText(overridePolicy?.rawValue)' in pln, 'SubtitlePlan.swift:197')
sites = [i + 1 for i, l in enumerate(ses) if 'SubtitleController(' in l]
check('three-product-construction-sites', sites == [66, 96, 252], 'sites=%s' % sites)
check('every-site-leaves-the-policy-nil',
      all(at(ses, n).endswith('controller = SubtitleController()') for n in sites),
      'lines: %s' % [at(ses, n) for n in sites])
check('no-site-passes-an-argument', sum(l.count('SubtitleController(') for l in ses) == 3, 'occurrences=%d' % sum(l.count('SubtitleController(') for l in ses))
sys.exit(1 if fails else 0)
