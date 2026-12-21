#!/usr/bin/env python3
"""f2-both-changes: the exemption was already written, it read the wrong spelling of the module name.

The gate carries `if 'Tests' in parts and hit.group(1) in ('Test',): continue`. On the newer tree, none of the 48 F2 findings
sits under a path component named exactly `Tests`: the tree names its test modules `-tests` and `-test`. So the exemption is
dead code, and the 35 findings it was written for are the proof.

Two changes, disjoint: the exemption learns the module's own spelling, and the three literal tokens stop matching inside
ordinary words. 48 findings become 10, and the 10 are the ones a reviewer would look at.
"""
import collections
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def run(gate, root, listfile):
    p = subprocess.run(['sh', str(F / gate), '--changed-files', str(F / listfile), str(F / root)],
                       capture_output=True, text=True)
    return p.returncode, p.stdout


before = [l for l in (F / 'f2-before.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
after = [l for l in (F / 'f2-after.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
before_src = (F / 'check-structure-before.sh').read_text(encoding='utf-8')

# 1. the numbers
check('the_two_changes_take_48_findings_to_10',
      len(before) == 48 and len(after) == 10,
      'before=%d after=%d' % (len(before), len(after)))

def cls(line):
    m = re.match(r"forbidden name token '(\w+)'", line)
    return m.group(1) if m else '?'


by_tok = collections.Counter(cls(l) for l in after)
check('the_10_are_3_stub_5_test_2_v4',
      by_tok['Stub'] == 3 and by_tok['Test'] == 5 and by_tok['V4'] == 2,
      ' '.join('%s=%d' % (k, by_tok[k]) for k in sorted(by_tok)))

# 2. the exemption is in the gate and keys on the capital spelling
check('the_gate_already_carries_an_exemption_for_the_capital_spelling',
      "if 'Tests' in parts and hit.group(1) in ('Test',):" in before_src,
      'the exemption exists before this patch')

rows = [l.split('\t') for l in (F / 'f2-classified.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('token\t')]
lit = [r for r in rows if 'Tests' in r[2].split('/')]
low = [r for r in rows if any(p.endswith(('tests', 'test')) for p in r[2].split('/'))]
check('none_of_the_48_sits_under_a_directory_named_Tests',
      len(lit) == 0, 'findings under a component named exactly Tests: %d' % len(lit))
check('37_of_the_48_sit_under_a_lowercase_test_module',
      len(low) == 37, 'in -tests/-test modules: %d' % len(low))

# 3. the fixture pair: the same type, two spellings of the module name
_rc, out_l = run('check-structure-before.sh', 'fx-module-lower-tests', 'l-lower.txt')
_rc2, out_l2 = run('check-structure-after.sh', 'fx-module-lower-tests', 'l-lower.txt')
_rc3, out_c = run('check-structure-before.sh', 'fx-module-capital-Tests', 'l-capital.txt')
_rc4, out_c2 = run('check-structure-after.sh', 'fx-module-capital-Tests', 'l-capital.txt')
check('the_lowercase_module_is_flagged_before_and_silent_after',
      'VIOLATION F2' in out_l and 'VIOLATION F2' not in out_l2,
      'media-tests/FooTests.swift: before fires, after silent')
check('the_capital_directory_was_already_exempt',
      'VIOLATION F2' not in out_c and 'VIOLATION F2' not in out_c2,
      'Tests/FooTests.swift: silent both times, which is the dead exemption working where it was written to')

# 4. the substring names are gone and the Stub in a tests module is not
check('the_three_substring_names_no_longer_appear',
      not any(n in ' '.join(after) for n in ('TemporalDepth', 'DepthTemporalEMA', 'VRLookTemplate')),
      'Temporal and Template hits cleared')
check('a_stub_inside_a_tests_module_still_appears',
      any('StubValidator' in l for l in after),
      'the exemption is for the Test token only')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f2-both-changes checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
