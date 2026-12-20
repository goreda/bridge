#!/usr/bin/env python3
"""latest-gate-has-no-counts: the gate in the LATEST tree has no counts mode and does not reject the flag either.

The fixture is clean: the v5 gate passes it. Add the flag the v6 gate defines and v5 turns PASS into FAIL with two
violations naming a directory that does not exist, printing no counts at all. v6 on the same fixture, and on a broken
copy of it, does what the flag says.

Every line below is produced by running the two shipped gates on the two shipped fixtures in this run.
"""
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'
V5 = F / 'check-structure-v5.sh'
V6 = F / 'check-structure-v6.sh'
CLEAN = F / 'fixture-clean'
BROKEN = F / 'fixture-broken'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def run(gate, *args):
    p = subprocess.run(['sh', str(gate)] + list(args), capture_output=True, text=True, cwd=str(F))
    return p.returncode, p.stdout


def rows(out):
    """The gate's own counts rows: three tab-separated fields, third one an integer."""
    got = []
    for line in out.splitlines():
        parts = line.split('\t')
        if len(parts) == 3 and parts[2].isdigit():
            got.append(parts)
    return got


v5_src = V5.read_text(encoding='utf-8')
v6_src = V6.read_text(encoding='utf-8')

# 1. the baseline: the clean fixture passes v5, so anything the flag adds is the flag's doing
rc, out = run(V5, 'fixture-clean')
check('v5_passes_the_clean_fixture', rc == 0 and out.strip() == 'check-structure: PASS',
      'exit=%d out=%r' % (rc, out.strip()[:60]))

# 2. the same call with the v6 flag: no counts, and two violations about a directory named --counts
rc2, out2 = run(V5, '--counts', 'fixture-clean')
phantom = [l for l in out2.splitlines() if '/--counts' in l]
check('v5_turns_pass_into_fail_when_asked_for_counts', rc2 == 1 and 'check-structure: FAIL' in out2,
      'exit=%d lines=%d' % (rc2, len(out2.splitlines())))
check('v5_reports_the_flag_as_a_missing_root', len(phantom) == 2 and not rows(out2),
      '%d violation(s) name <cwd>/--counts, %d count rows' % (len(phantom), len(rows(out2))))
check('v5_has_no_counts_mode_to_reject_the_flag', '--counts' not in v5_src and 'counts_mode' not in v5_src,
      'v5 never mentions the flag: it cannot reject what it does not know')

# 3. v6 answers the same call: no rows on a clean tree, a HEADER row on the broken one, exit 0 both times
rc3, out3 = run(V6, '--counts', 'fixture-clean')
rc4, out4 = run(V6, '--counts', 'fixture-broken')
check('v6_counts_on_clean_is_empty_and_quiet', rc3 == 0 and rows(out3) == [] and 'VIOLATION' not in out3,
      'exit=%d rows=%d' % (rc3, len(rows(out3))))
check('v6_counts_on_broken_names_the_file_and_the_rule',
      rc4 == 0 and rows(out4) == [['Sources/gor/Media/ProbeUser.swift', 'HEADER', '1']],
      'exit=%d rows=%s' % (rc4, rows(out4)))

# 4. the two gates are siblings in the snapshot store, and the one with the mode was committed later
gates = [l.split('\t') for l in (F / 'gates.tsv').read_text(encoding='utf-8').splitlines()
         if l.strip() and not l.startswith('snapshot\t')]
by_snapshot = {g[0]: g for g in gates}
check('both_gates_are_siblings_in_the_snapshot_store',
      set(by_snapshot) == {'LATEST', 'bea7bd8d'} and all(g[1].endswith('tools/check-structure.sh') for g in gates),
      ' '.join('%s:%s' % (g[0], g[1]) for g in gates))
check('the_gate_with_the_mode_is_the_later_commit',
      by_snapshot['LATEST'][5] < by_snapshot['bea7bd8d'][5],
      'LATEST %s < bea7bd8d %s' % (by_snapshot['LATEST'][5], by_snapshot['bea7bd8d'][5]))
check('versions_and_flags_match_the_shipped_copies',
      by_snapshot['LATEST'][3] == 'v5' and by_snapshot['LATEST'][4] == 'no'
      and by_snapshot['bea7bd8d'][3] == 'v6' and by_snapshot['bea7bd8d'][4] == 'yes'
      and 'counts_mode' in v6_src,
      'v5: no mode, v6: mode')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS latest-gate-has-no-counts checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
