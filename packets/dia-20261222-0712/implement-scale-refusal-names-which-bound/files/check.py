#!/usr/bin/env python3
"""implement-scale-refusal-names-which-bound: each refusal names its bound, the shipped read still answers nil, the accepted target is the shipped arithmetic."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
arith = [l for l in lines if l.startswith('ARITHMETIC ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


by_case = dict((c['case'], c) for c in calls)
refused = [c for c in calls if c.get('outcome') == 'refused']
accepted = [c for c in calls if c.get('outcome', '').startswith('scale(')]

check('adds-each-bound-refusal-has-its-own-case',
      by_case.get('below-minimum', {}).get('reason') == 'belowMinimum(%s)' % by_case.get('below-minimum', {}).get('target', '')
      and by_case.get('above-maximum', {}).get('reason') == 'aboveMaximum(%s)' % by_case.get('above-maximum', {}).get('target', '')
      and by_case.get('non-finite-input', {}).get('reason') == 'nonFiniteInput'
      and by_case.get('non-finite-target', {}).get('reason') == 'nonFiniteTarget'
      and len(set(c.get('reason') for c in refused)) == 4,
      'the four facts are four cases and each bound case carries the target it saw')

check('keeps-the-shipped-read-answers-nil',
      all(c.get('shipped') == 'nil' for c in refused)
      and all(c.get('shipped') == c.get('outcome', '')[len('scale('):-1] for c in accepted),
      'adjustedScale answers nil for a refusal and the accepted value otherwise')

check('keeps-the-accepted-target-is-the-same-arithmetic',
      bool(arith) and arith[-1] == 'ARITHMETIC target = reset ? defaultScale : current + delta',
      'the accepted target is the shipped arithmetic, not a clamp')

check('keeps-the-refusal-type-is-named',
      'ScaleRefusal' in spec and 'adjustedScaleOutcome' in spec,
      'the change names the refusal type and the named read that answers it')

check('keeps-a-refusal-does-not-become-a-value',
      all(c.get('shipped') == 'nil' and not c.get('outcome', '').startswith('scale(') for c in refused),
      'no refusal line carries a scale value')

check('keeps-the-card-names-its-base-by-bytes',
      '937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
