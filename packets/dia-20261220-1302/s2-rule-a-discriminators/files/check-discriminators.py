#!/usr/bin/env python3
"""s2-rule-a-discriminators: the fixtures that tell the chosen rule from the rejected one, and the numbers re-measured.

The earlier card's four fixtures were all MPV, so none of them exercised the GorAV half of the exemption, and none had a
readable Engine line inside a broken 4-line header - the two cases the ruling turns on. A fixture set that cannot tell the
chosen rule from the rejected one is not evidence for the choice. This adds them, with a negative control beside each, and
re-measures 23 / 11 / 8 in this run rather than quoting the earlier one.
"""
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


def s2(gate, root, listfile):
    p = subprocess.run(['sh', str(F / gate), '--changed-files', str(F / listfile), str(F / root)],
                       capture_output=True, text=True)
    return [l for l in p.stdout.splitlines() if 'VIOLATION S2' in l]


GATES = ('check-structure-before.sh', 'check-structure-after-header-bound.sh',
         'check-structure-after-declaration-only.sh')

# 1. the GorAV half: declared gorav and imports GorAV must be silent; declared mpv and imports GorAV must fire
g1 = [len(s2(g, 'fx-gorav-declared-gorav-used', 'one-file.txt')) for g in GATES]
check('gorav_declared_gorav_used_is_silent_under_the_rule',
      g1[0] == 1 and g1[1] == 0 and g1[2] == 0,
      'before=%d header-bound=%d declaration-only=%d' % tuple(g1))
g2 = [len(s2(g, 'fx-mpv-declared-gorav-used', 'one-file.txt')) for g in GATES]
check('mpv_declared_gorav_used_still_fires_under_both_variants',
      g2[0] == 1 and g2[1] == 1 and g2[2] == 1,
      'before=%d header-bound=%d declaration-only=%d - the per-engine case' % tuple(g2))

# 2. the header-bound case: a readable Engine line inside a broken header
g3 = [len(s2(g, 'fx-both-declared-broken-header', 'one-file.txt')) for g in GATES]
check('broken_header_with_readable_engine_line_fires_under_the_chosen_rule',
      g3[0] == 1 and g3[1] == 1 and g3[2] == 0,
      'before=%d header-bound=%d declaration-only=%d - this is the fixture that separates the two readings'
      % tuple(g3))

# 3. the negative control: the same file with a valid header is silent, so a fixture that never fires cannot pass
g4 = [len(s2(g, 'fx-both-declared-valid-header', 'one-file.txt')) for g in GATES]
check('the_negative_control_is_silent_under_the_rule_and_fired_before',
      g4[0] == 1 and g4[1] == 0 and g4[2] == 0,
      'before=%d header-bound=%d declaration-only=%d' % tuple(g4))

# 4. the real tree, measured in this run
counts = {}
for name, gate in (('before', GATES[0]), ('header-bound', GATES[1]), ('declaration-only', GATES[2])):
    p = subprocess.run(['sh', str(F / gate), '--changed-files', str(F / 's2-files.txt'), '.'],
                       cwd=str(GOR), capture_output=True, text=True)
    counts[name] = len([l for l in p.stdout.splitlines() if 'VIOLATION S2' in l])
check('23_before_11_header_bound_and_8_declaration_only_are_reproduced_here',
      counts['before'] == 23 and counts['header-bound'] == 11 and counts['declaration-only'] == 8,
      'before=%d header-bound=%d declaration-only=%d' % (counts['before'], counts['header-bound'],
                                                         counts['declaration-only']))

# 5. why the two files stay in the 11: the header pattern rejects a hyphen in the file stem
m1 = re.search(r"m1 = re\.match\(r'(\^// [^']+)'", (F / GATES[1]).read_text(encoding='utf-8')).group(1)
rx = re.compile(m1)
check('the_two_staying_files_fail_on_the_hyphen_in_their_file_name',
      rx.match('// App/AppDelegate-Menu.swift') is None
      and rx.match('// Controller/PPController-Crop.swift') is None
      and rx.match('// App/AppDelegateMenu.swift') is not None,
      'the stem pattern allows no hyphen, so AppDelegate-Menu and PPController-Crop never parse')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS s2-rule-a-discriminators checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
