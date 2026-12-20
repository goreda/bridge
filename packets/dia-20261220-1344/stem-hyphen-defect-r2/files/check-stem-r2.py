#!/usr/bin/env python3
"""stem-hyphen-defect-r2: the same input, the shipped gate and the same gate with one character class widened.

The r1 packet changed the file name and the header lines together, so it never ran the same input through a reversed
gate. This one holds the input still: one directory, two files, one list. Gate A is the tree's gate byte for byte
(sha256 08fff5a53905e8170758221fda3d778d3514b26296dc4fad106e673781f099a9); gate B differs from it in one line and in
that line by one character class. Both transcripts are in the packet and are re-derived here, so a transcript that
drifts from the run fails the card.

What the reversal shows, and what it does not: widening the stem class turns 2 findings into 1. The finding that remains
is the namesake rule comparing the stem `Probe-Unit` against the declared type `ProbeUnit` - a second defect in a second
rule, which this card does not claim to fix and does not card.
"""
import hashlib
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


def transcript(gate):
    p = subprocess.run(['sh', str(F / gate), '--changed-files', str(F / 'input' / 'list.txt'), str(F / 'input')],
                       capture_output=True, text=True)
    body = '# sh files/%s --changed-files files/input/list.txt files/input\n' % gate
    text = body + p.stdout + 'EXIT %d\n' % p.returncode
    return text.replace(str(HERE), '<PACKET>')


a = (F / 'gate-a.sh').read_text(encoding='utf-8')
b = (F / 'gate-b.sh').read_text(encoding='utf-8')
tree_gate = (GOR / 'tools' / 'check-structure.sh').read_bytes()
check('gate_a_is_the_tree_gate_byte_for_byte',
      hashlib.sha256((F / 'gate-a.sh').read_bytes()).hexdigest() == hashlib.sha256(tree_gate).hexdigest(),
      'sha256 %s' % hashlib.sha256(tree_gate).hexdigest()[:16])

old_cls, new_cls = r'([A-Za-z0-9_.+]+)', r'([A-Za-z0-9_.+-]+)'
la, lb = a.splitlines(), b.splitlines()
diff = [(i, x, y) for i, (x, y) in enumerate(zip(la, lb)) if x != y]
check('the_two_gates_differ_on_exactly_one_line', len(la) == len(lb) and len(diff) == 1, 'lines=%d' % len(diff))
if len(diff) == 1:
    i, x, y = diff[0]
    check('that_line_differs_only_in_the_stem_character_class',
          x.replace(old_cls, 'X') == y.replace(new_cls, 'X') and old_cls in x and new_cls in y,
          'line %d: %s -> %s' % (i + 1, old_cls, new_cls))

inputs = sorted(str(p.relative_to(F / 'input')) for p in (F / 'input').rglob('*') if p.is_file())
check('one_input_tree_serves_both_runs', inputs == ['Sources/gor/Playback/Consumer.swift',
                                                    'Sources/gor/Playback/Probe-Unit.swift',
                                                    'docs/STATIONS.tsv', 'list.txt'], ', '.join(inputs))

ra, rb = transcript('gate-a.sh'), transcript('gate-b.sh')
check('run_a_matches_its_transcript', ra == (F / 'run-a.txt').read_text(encoding='utf-8'), 'gate A, same input')
check('run_b_matches_its_transcript', rb == (F / 'run-b.txt').read_text(encoding='utf-8'), 'gate B, same input')

fa = [l for l in ra.splitlines() if 'VIOLATION' in l]
fb = [l for l in rb.splitlines() if 'VIOLATION' in l]
check('gate_a_reports_two_findings_and_exits_1',
      len(fa) == 2 and ra.rstrip().endswith('EXIT 1')
      and any('missing/inexact 4-line header' in l for l in fa)
      and any('does not declare its namesake type Probe-Unit' in l for l in fa),
      'findings=%d' % len(fa))
check('gate_b_reports_one_finding_and_still_exits_1',
      len(fb) == 1 and rb.rstrip().endswith('EXIT 1')
      and 'does not declare its namesake type Probe-Unit' in fb[0],
      'findings=%d' % len(fb))
check('the_header_finding_is_the_one_the_reversal_removes',
      [l for l in fa if '4-line header' in l] and not [l for l in fb if '4-line header' in l],
      'header finding present in A, absent in B')
check('the_namesake_finding_is_identical_in_both_runs',
      [l for l in fa if 'namesake' in l] == [l for l in fb if 'namesake' in l] == fb,
      'the residue is a second defect in a second rule, not the header rule')

spec = (HERE / 'SPEC.md').read_text(encoding='utf-8')
check('the_card_claims_the_lexical_defect_only',
      'lexical' in spec and 'S2' not in spec.replace('S2 is not claimed', '') and 'eleven' not in spec,
      'no S2 causation, no eleven-file claim')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS stem-hyphen-defect-r2 checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
