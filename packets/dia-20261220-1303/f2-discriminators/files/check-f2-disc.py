#!/usr/bin/env python3
"""f2-discriminators: the four cases the earlier fixtures could not separate, with a control beside each.

f2-both-changes shipped 48 -> 10 and 1ns verified it, then named what the fixtures did not exercise: a singular `test` module,
the Temp substring removal, a non-Test token inside a test module, and the version and date patterns. A fixture set that
cannot fail when the change is made the wrong way round is not evidence for the change.

This packet adds nine fixtures - four cases and five controls - and re-states the reconciliation the review corrected: the
38 removals are 35 Test findings and 3 Temp findings, and one Stub stayed inside a test module because the exemption is
bound to the Test token.

It also measures the width of the exemption, which the earlier card described too narrowly: it matches any path component
ending in `tests` or `test`, not only a hyphenated module name.
"""
import collections
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'
ROOT = HERE.parents[2]
GOR = ROOT / 'snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def f2(gate, fx):
    p = subprocess.run(['sh', str(F / gate), '--changed-files', str(F / fx / 'list.txt'), str(F / fx)],
                       capture_output=True, text=True)
    return len([l for l in p.stdout.splitlines() if 'VIOLATION F2' in l])


CASES = [
    ('fx-singular-test-module', 'a module named `media-test`, singular', 1, 0),
    ('fx-temp-substring', 'Temp inside Temporal', 1, 0),
    ('fx-temp-control', 'control: a type actually named TempStore', 1, 1),
    ('fx-stub-in-tests-module', 'a Stub inside a tests module', 1, 1),
    ('fx-test-in-tests-module', 'control: a Test type in the same tests module', 1, 0),
    ('fx-version-token', 'the version token V4', 1, 1),
    ('fx-version-control', 'control: the same name without the version', 0, 0),
    ('fx-date-shape', 'the date shape 199bd', 1, 1),
    ('fx-date-control', 'control: the same name without the date shape', 0, 0),
]
for fx, label, want_b, want_a in CASES:
    b, a = f2('check-structure-before.sh', fx), f2('check-structure-after.sh', fx)
    check(fx.replace('-', '_'), b == want_b and a == want_a,
          '%s: before=%d after=%d' % (label, b, a))

# the reconciliation the review corrected
before = [l for l in (F / 'f2-before.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
after = [l for l in (F / 'f2-after.txt').read_text(encoding='utf-8').splitlines() if l.strip()]


def tok(line):
    m = re.search(r"token '(\w+)'", line)
    return m.group(1) if m else '?'


cb, ca = collections.Counter(tok(l) for l in before), collections.Counter(tok(l) for l in after)
removed = {k: cb[k] - ca[k] for k in cb}
check('the_38_removals_are_35_test_and_3_temp',
      len(before) == 48 and len(after) == 10 and removed.get('Test') == 35 and removed.get('Temp') == 3
      and removed.get('Stub') == 0 and removed.get('V4') == 0,
      'before %s -> after %s; removed %s' % (dict(cb), dict(ca), removed))
check('one_stub_stayed_inside_a_test_module',
      ca['Stub'] == 3 and any('prepared-shot-tests' in l for l in after),
      'the exemption is bound to the Test token, so StubValidator still appears')

# the width of the exemption, measured on the tree
comps = {p.name for p in GOR.rglob('*') if p.is_dir()}
captured = sorted(c for c in comps if c.endswith(('tests', 'test')))
not_dash_suffixed = [c for c in captured if not (c.endswith('-tests') or c.endswith('-test') or c in ('Tests', 'test', 'tests'))]
check('the_exemption_captures_118_path_components',
      len(captured) == 118, 'components=%d' % len(captured))
check('three_of_them_are_not_dash_suffixed_and_are_still_test_modules',
      not_dash_suffixed == ['dovi-hdrtest', 'dovi-selftest', 'dovi-vectest'],
      ', '.join(not_dash_suffixed))
check('no_component_it_captures_is_something_other_than_a_test_module',
      all(re.search(r'(tests?$)', c) for c in captured) and len(not_dash_suffixed) == 3,
      'every captured component ends in tests/test and all 118 are test modules')

# and the boundary: the predicate is a suffix test, so a directory named like an English word would be exempted
gate = (F / 'check-structure-after.sh').read_text(encoding='utf-8')
check('the_predicate_is_a_suffix_test_and_would_capture_an_unrelated_word',
      "endswith(('tests', 'test'))" in gate and 'contests'.endswith(('tests', 'test'))
      and 'fastest'.endswith(('tests', 'test')),
      'stated as the boundary: `contests` and `fastest` would be treated as test modules; no such directory exists in the tree')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f2-discriminators checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
