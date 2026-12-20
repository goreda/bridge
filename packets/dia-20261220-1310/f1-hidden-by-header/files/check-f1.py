#!/usr/bin/env python3
"""f1-hidden-by-header: v5's namesake rule cannot run on a file whose header fails, so 116 of the 152 F1 findings are
invisible to it.

v5 reports a header violation and then `continue`s (v5:186-188), so every rule after it - F1 among them - never runs for
that file. v6 evaluates each rule independently (its own comment at 199cv item 2a) and files F1 under its own class.

Demonstrated on one fixture: a file with no 4-line header whose type does not carry the file's name. v5 reports the header
and S4 and no F1 at all; v6 --counts reports HEADER, F1, S4 and the no-valid-headers signal.

Then the population: of the 152 F1 findings the newer gate records, 116 sit on files whose header fails under either
pattern, 2 on files whose header only v6's hyphen rule accepts, and 34 on files whose header both accept.
"""
import collections
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'
V5 = F / 'check-structure-v5.sh'
V6 = F / 'check-structure-v6.sh'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def run(gate, *args):
    p = subprocess.run(['sh', str(gate)] + list(args), capture_output=True, text=True, cwd=str(F))
    return p.returncode, p.stdout


v5_src = V5.read_text(encoding='utf-8')
v6_src = V6.read_text(encoding='utf-8')

# 1. the code path: v5 continues past the header, v6 does not
check('v5_continues_past_a_failed_header',
      "viol(f'header: missing/inexact 4-line header: {f}')\n            continue" in v5_src,
      'the continue sits immediately after the header violation')
check('v6_does_not_continue_past_it',
      "viol(f'header: missing/inexact 4-line header: {f}')\n            continue" not in v6_src
      and 'never stops the other rules' in v6_src,
      'v6 carries the 199cv item 2a comment instead of a continue')

# 2. the fixture: one file, no header, type does not carry the file's name
rc5, out5 = run(V5, 'fixture')
rc6, out6 = run(V6, '--counts', 'fixture')
check('v5_reports_no_f1_on_that_file', rc5 == 1 and 'F1' not in out5 and 'header: missing/inexact' in out5,
      'exit=%d, F1 lines=%d' % (rc5, out5.count('VIOLATION F1')))
check('v6_reports_f1_on_the_same_file',
      rc6 == 0 and 'Sources/gor/media/Widget.swift\tF1\t1' in out6,
      'exit=%d, F1 row present=%s' % (rc6, 'Sources/gor/media/Widget.swift\tF1\t1' in out6))
check('the_fixture_file_really_lacks_a_namesake_type',
      'struct Gadget' in (F / 'fixture/Sources/gor/media/Widget.swift').read_text(encoding='utf-8')
      and 'struct Widget' not in (F / 'fixture/Sources/gor/media/Widget.swift').read_text(encoding='utf-8'),
      'declares Gadget in Widget.swift, so F1 has something to find')

# 3. the population
rows = [l.split('\t') for l in (F / 'f1-files.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]
c = collections.Counter((r[1], r[2]) for r in rows)
check('the_152_f1_findings_split_116_2_34',
      len(rows) == 152 and c[('no', 'no')] == 116 and c[('no', 'yes')] == 2 and c[('yes', 'yes')] == 34,
      'no/no=%d no/yes=%d yes/yes=%d' % (c[('no', 'no')], c[('no', 'yes')], c[('yes', 'yes')]))
check('116_of_152_are_unreachable_by_the_v5_rule',
      c[('no', 'no')] == 116 and round(100.0 * 116 / len(rows)) == 76,
      '116 of 152 = 76 percent sit on a file v5 stops at the header')

# 4. and the four F1 lines v5 did report are all on files whose header it accepts
four = [l.split('\t') for l in (F / 'v5-f1-files.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]
M1_5 = re.compile(r'^// ([A-Za-z][A-Za-z0-9]*)/([A-Za-z0-9_.+]+)\.swift\s*$')
M2 = re.compile(r'^// \S.*$')
M3 = re.compile(r'^// Uses: .+$')
M4 = re.compile(r'^// Engine: (mpv|gorav|both|none)\s*$')
check('the_four_v5_f1_lines_all_have_valid_headers',
      len(four) == 4 and all(M1_5.match(r[1]) and M2.match(r[2]) and M3.match(r[3]) and M4.match(r[4])
                             for r in four),
      'all 4 parse under v5 own header rule, which is the only way it reaches F1')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f1-hidden-by-header checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
