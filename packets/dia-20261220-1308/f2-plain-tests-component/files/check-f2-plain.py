#!/usr/bin/env python3
"""f2-plain-tests-component: the exemption claims a path component that is not hyphenated at all.

f2-discriminators measured the width and stated it: `any(p == 'Tests' or p.endswith(('tests', 'test')) for p in parts)`.
Every fixture it ships is a hyphenated module name, so the non-hyphenated half of that sentence was asserted, not
measured. This packet measures it: a module directory named `tests`, a control named `testing` that must still fire, a
hyphenated control, and a wrong-way arm that applies a hyphen-only rule and expects the plain fixture to fire.
"""
import pathlib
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
    p = subprocess.run(['sh', str(gate), '--changed-files', str(F / fx / 'list.txt'), str(F / fx)],
                       capture_output=True, text=True)
    return len([l for l in p.stdout.splitlines() if 'VIOLATION F2' in l])


BEFORE = F / 'check-structure-before.sh'
AFTER = F / 'check-structure-after.sh'

b_plain, a_plain = f2(BEFORE, 'fx-plain-tests-dir'), f2(AFTER, 'fx-plain-tests-dir')
check('plain_tests_dir_fires_before_and_is_exempt_after', b_plain == 1 and a_plain == 0,
      'a directory named `tests`, no hyphen: before=%d after=%d' % (b_plain, a_plain))

b_testing, a_testing = f2(BEFORE, 'fx-testing-dir'), f2(AFTER, 'fx-testing-dir')
check('control_testing_dir_still_fires', b_testing == 1 and a_testing == 1,
      'the same type one letter further from the suffix: before=%d after=%d' % (b_testing, a_testing))

b_hy, a_hy = f2(BEFORE, 'fx-hyphen-tests'), f2(AFTER, 'fx-hyphen-tests')
check('control_hyphen_tests_dir_is_exempt', b_hy == 1 and a_hy == 0,
      'the hyphenated module the earlier fixtures used: before=%d after=%d' % (b_hy, a_hy))

# the wrong-way arm: a rule that only exempts hyphenated modules
wrong = F / '.wrong-way-gate.sh'
wrong.write_text(AFTER.read_text(encoding='utf-8').replace("('tests', 'test')", "('-tests', '-test')"), encoding='utf-8')
w_plain = f2(wrong, 'fx-plain-tests-dir')
check('wrong_way_rule_fires_on_the_plain_component', w_plain == 1 and a_plain == 0,
      'hyphen-only rule: plain=%d, the shipped rule: %d' % (w_plain, a_plain))
w_hy = f2(wrong, 'fx-hyphen-tests')
check('wrong_way_rule_keeps_the_hyphenated_component_exempt', w_hy == 0,
      'the mutation narrows the width and does not break the hyphenated case: %d' % w_hy)
wrong.unlink()

comps = sorted({p.name for p in GOR.rglob('*') if p.is_dir()})
captured = sorted(c for c in comps if c.endswith(('tests', 'test')))
check('the_exemption_captures_118_path_component_names', len(captured) == 118, 'names=%d' % len(captured))

plain_dirs = sorted(str(p.relative_to(GOR)) for p in GOR.rglob('*') if p.is_dir() and p.name.endswith(('tests', 'test')) and '-' not in p.name)
plain_swift = sorted(str(p.relative_to(GOR)) for d in plain_dirs for p in (GOR / d).rglob('*.swift'))
check('two_components_are_non_hyphenated_and_both_are_named_tests',
      plain_dirs == ['Packages/gorav/Sources/GorAVAudioClock/tests', 'Packages/gorav/Sources/GorAVE1CopyAudit/tests'],
      ', '.join(plain_dirs))
check('no_swift_file_sits_under_them_so_none_is_exempted_by_them_today', plain_swift == [],
      'swift files beneath the two plain components: %d - the first one added is the first case the wide half exempts' % len(plain_swift))

swift = [p for p in GOR.rglob('*.swift') if '.git' not in p.parts]
check('the_tree_holds_460_swift_files', len(swift) == 460, 'files=%d' % len(swift))

check('the_predicate_is_a_suffix_test_and_plain_tests_matches_it',
      'tests'.endswith(('tests', 'test')) and not 'testing'.endswith(('tests', 'test'))
      and "p == 'Tests' or p.endswith(('tests', 'test'))" in AFTER.read_text(encoding='utf-8'),
      '`tests` matches the suffix, `testing` does not')

check('the_before_gate_could_not_exempt_a_lowercase_tests_component',
      "'Tests' in parts and hit.group(1) in ('Test',)" in BEFORE.read_text(encoding='utf-8')
      and "p == 'Tests' or p.endswith" not in BEFORE.read_text(encoding='utf-8'),
      'the before arm matched the capital-T directory only, which is why the fixture fires there')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f2-plain-tests-component checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
