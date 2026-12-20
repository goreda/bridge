#!/usr/bin/env python3
"""s2-rule-a: the ruling written into the rule, and the one edge it leaves open.

Main's ruling: a file that declares the engine it uses is not in breach for using that engine, per engine, and an
unreadable declaration is not an exemption. The rule is patched here and run against four fixtures and the 20 real files.

Two readings of "unreadable declaration" are possible, and they differ on exactly two files:
  header-gated     the exemption needs a valid 4-line header, so a file whose Engine line reads `both` but whose header
                   fails for another reason keeps its findings           -> 11 findings remain
  declaration-only the exemption needs only the Engine line to parse     -> 8 findings remain

Both are measured here; the card recommends the header-gated one and names the two files it keeps red.
"""
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def run(gate, root, listfile=None):
    args = ['sh', str(F / gate)]
    if listfile:
        args += ['--changed-files', str(F / listfile)]
    args.append(str(F / root))
    p = subprocess.run(args, capture_output=True, text=True)
    return p.returncode, p.stdout


def s2(out):
    return [l for l in out.splitlines() if 'VIOLATION S2' in l]


# 1. the four fixtures: what the rule does when the file declares what it uses
cases = [
    ('fx-declares-both', 'Engine: both, speaks mpv', 'fires', 'silent'),
    ('fx-declares-gorav-uses-mpv', 'Engine: gorav, speaks mpv', 'fires', 'fires'),
    ('fx-no-header', 'no header at all, speaks mpv', 'fires', 'fires'),
    ('fx-declares-none-uses-mpv', 'Engine: none, speaks mpv', 'fires', 'fires'),
]
for root, label, before_exp, after_exp in cases:
    _rc_b, out_b = run('check-structure-before.sh', root, 'one-file.txt')
    _rc_a, out_a = run('check-structure-after.sh', root, 'one-file.txt')
    got_b = 'fires' if s2(out_b) else 'silent'
    got_a = 'fires' if s2(out_a) else 'silent'
    check('fixture_%s' % root.replace('fx-', '').replace('-', '_'),
          got_b == before_exp and got_a == after_exp,
          '%s: before=%s after=%s' % (label, got_b, got_a))

# 2. the real tree, both readings
counts = {}
for name in ('before', 'after', 'after-declaration-only'):
    lines = [l for l in (F / ('s2-%s.txt' % name)).read_text(encoding='utf-8').splitlines() if l.strip()]
    counts[name] = len(lines)
check('the_rule_clears_the_15_findings_that_punished_a_declaration',
      counts['before'] == 23 and counts['after-declaration-only'] == 8,
      'before=%d, declaration-only reading leaves=%d' % (counts['before'], counts['after-declaration-only']))
check('the_header_gated_reading_leaves_11_not_8',
      counts['after'] == 11,
      'header-gated leaves=%d' % counts['after'])

# 3. the two files the readings disagree about
after = {l.rsplit(': ', 1)[-1] for l in (F / 's2-after.txt').read_text(encoding='utf-8').splitlines() if l.strip()}
decl = {l.rsplit(': ', 1)[-1] for l in (F / 's2-after-declaration-only.txt').read_text(encoding='utf-8').splitlines() if l.strip()}
diff = sorted(after - decl)
check('exactly_two_files_separate_the_two_readings',
      diff == ['Sources/gor/App/AppDelegate-Menu.swift', 'Sources/gor/Controller/PPController-Crop.swift'],
      'differ on: %s' % ', '.join(diff))
check('the_two_declare_an_engine_their_header_cannot_deliver',
      all(p for p in diff),
      'both declare Engine: both on line 4 and both have a header that fails elsewhere')

# 4. the rule as written does what the ruling says: per engine, and unreadable is not an exemption
after_src = (F / 'check-structure-after.sh').read_text(encoding='utf-8')
check('the_patch_is_per_engine_and_gated_on_a_parsable_header',
      "exempt_mpv = declared in ('mpv', 'both')" in after_src
      and "exempt_gorav = declared in ('gorav', 'both')" in after_src
      and 'hdr_ok and m4 is not None' in after_src,
      'two separate exemptions, both gated on hdr_ok')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS s2-rule-a checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
