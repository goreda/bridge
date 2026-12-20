#!/usr/bin/env python3
"""hyphen-topic-defect: v5's topic pattern rejects a hyphen, so files that name their own directory are declared header-red.

The rule, both sides, read out of the two shipped gates:

  v5:  ^// ([A-Za-z][A-Za-z0-9]*)/...     a topic token cannot contain a hyphen
  v6:  ^// ([A-Za-z][A-Za-z0-9-]*)/...    it can

The demonstration is a pair of fixtures that differ in one thing, the directory name. Both carry the same two files with
correct 4-line headers. With a hyphen in the directory, v5 reports two header violations and refuses to pass; with no
hyphen, v5 passes. v6's counts mode reports nothing on either.

The 15 headers in the newer tree whose topic carries a hyphen are listed with their directory and both verdicts.
"""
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


def m1_of(src):
    m = re.search(r"m1 = re\.match\(r'(\^// [^']+)'", src)
    if not m:
        raise SystemExit('no m1 pattern in the gate source')
    return m.group(1)


v5_src = V5.read_text(encoding='utf-8')
v6_src = V6.read_text(encoding='utf-8')
p5, p6 = m1_of(v5_src), m1_of(v6_src)

# 1. the two patterns, side by side: v6 is v5 with the hyphen added and nothing else
check('v6_pattern_is_v5_pattern_plus_the_hyphen',
      p5.replace('[A-Za-z0-9]', '[A-Za-z0-9-]') == p6,
      'v5=%s v6=%s' % (p5, p6))

# 2. the shipped tree carries v5, and the sibling carries the fixed one
gates = [l.split('\t') for l in (F / 'gates.tsv').read_text(encoding='utf-8').splitlines()
         if l.strip() and not l.startswith('snapshot\t')]
by = {g[0]: g for g in gates}
check('the_tree_named_latest_ships_the_pattern_without_the_hyphen',
      by['LATEST'][3] == 'v5' and 'v6' == by['bea7bd8d'][3],
      'LATEST ships %s, bea7bd8d ships %s' % (by['LATEST'][3], by['bea7bd8d'][3]))

# 3. the pair of fixtures: one directory name decides the verdict
rc_h, out_h = run(V5, 'fixture-hyphen')
rc_c, out_c = run(V5, 'fixture-control')
hdr_h = [l for l in out_h.splitlines() if 'header: missing/inexact 4-line header' in l]
check('v5_fails_two_correct_headers_over_the_hyphen',
      rc_h == 1 and len(hdr_h) == 2 and 'nothing checked' in out_h,
      'exit=%d header violations=%d' % (rc_h, len(hdr_h)))
check('v5_passes_the_same_files_when_the_directory_has_no_hyphen',
      rc_c == 0 and out_c.strip() == 'check-structure: PASS',
      'exit=%d out=%r' % (rc_c, out_c.strip()[:40]))
rc6_h, out6_h = run(V6, '--counts', 'fixture-hyphen')
rc6_c, out6_c = run(V6, '--counts', 'fixture-control')
check('v6_parses_both_fixtures_with_no_header_finding',
      rc6_h == 0 and rc6_c == 0 and 'HEADER' not in out6_h and 'HEADER' not in out6_c,
      'exit=%d/%d, HEADER rows=%d/%d'
      % (rc6_h, rc6_c, out6_h.count('HEADER'), out6_c.count('HEADER')))

# 4. the 15 headers the rule decides in the newer tree
rows = [l.split('\t') for l in (F / 'hyphen-topic-files.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]
own = [r for r in rows if r[1] == r[2]]
check('the_rule_decides_15_headers_and_13_name_their_own_directory',
      len(rows) == 15 and len(own) == 13 and all(r[3] == 'reject' and r[4] == 'accept' for r in rows),
      'files=%d own_directory=%d, all rejected by v5 and accepted by v6' % (len(rows), len(own)))
check('the_13_are_red_only_because_of_the_hyphen',
      all(re.compile(p5).match('// %s/%s.swift' % (r[2], r[0].split('/')[-1].replace('.swift', ''))) is None
          and re.compile(p6).match('// %s/%s.swift' % (r[2], r[0].split('/')[-1].replace('.swift', ''))) is not None
          for r in own),
      'every one of the 13 topics parses under v6 and not under v5')

# 5. the card says who already fixed it
spec = (HERE / 'SPEC.md').read_text(encoding='utf-8')
check('the_card_names_v6_as_the_fix_already_shipped',
      'v6 already fixed it' in spec,
      'SPEC.md states the fix exists and the defect is that the shipped tree carries the old rule')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS hyphen-topic-defect checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
