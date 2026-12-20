#!/usr/bin/env python3
"""f1-namesake-hyphen: a legal file name can never satisfy the namesake rule when the name carries a hyphen.

The header rule is taken out of the picture on purpose: files/gate.sh is the gate with the stem character class
already widened - sha256 5ad59c90464ec3c96facef61666adab82d43d5293016cf6280b0af2c7bc24607, the gate B the lab recorded
when it verified stem-hyphen-defect-r2 - so both inputs parse their headers. The only difference between the two inputs
is the file name and the header's stem token, which has to match the name.

With the header rule satisfied, the namesake rule still reports `Probe-Unit.swift` and passes `ProbeUnit.swift`: it
builds its expectation from the file's stem, and no Swift type can be named `Probe-Unit`. A file whose name is legal and
whose header is correct can never satisfy F1.
"""
import hashlib
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def transcript(d):
    p = subprocess.run(['sh', str(F / 'gate.sh'), '--changed-files', str(F / ('in-' + d) / 'list.txt'),
                        str(F / ('in-' + d))], capture_output=True, text=True)
    text = '# sh files/gate.sh --changed-files files/in-%s/list.txt files/in-%s\n' % (d, d) + p.stdout + 'EXIT %d\n' % p.returncode
    return text.replace(str(HERE), '<PACKET>')


RECORDED_GATE = '5ad59c90464ec3c96facef61666adab82d43d5293016cf6280b0af2c7bc24607'
check('gate_carries_the_recorded_sha',
      hashlib.sha256((F / 'gate.sh').read_bytes()).hexdigest() == RECORDED_GATE,
      'sha256 %s, the gate B the lab recorded on stem-hyphen-defect-r2' % RECORDED_GATE[:16])

a_dir, b_dir = F / 'in-a', F / 'in-b'
a_files = sorted(str(p.relative_to(a_dir)) for p in a_dir.rglob('*') if p.is_file())
b_files = sorted(str(p.relative_to(b_dir)) for p in b_dir.rglob('*') if p.is_file())
check('the_two_inputs_hold_the_same_file_set_but_for_the_name',
      a_files == ['Sources/gor/Playback/Consumer.swift', 'Sources/gor/Playback/Probe-Unit.swift', 'docs/STATIONS.tsv', 'list.txt']
      and b_files == ['Sources/gor/Playback/Consumer.swift', 'Sources/gor/Playback/ProbeUnit.swift', 'docs/STATIONS.tsv', 'list.txt'],
      'A: Probe-Unit.swift, B: ProbeUnit.swift')

a_src = (a_dir / 'Sources/gor/Playback/Probe-Unit.swift').read_text(encoding='utf-8').splitlines()
b_src = (b_dir / 'Sources/gor/Playback/ProbeUnit.swift').read_text(encoding='utf-8').splitlines()
check('the_sources_differ_only_on_the_header_line_and_only_by_the_hyphen',
      len(a_src) == len(b_src) and a_src[1:] == b_src[1:]
      and a_src[0].replace('-', '') == b_src[0].replace('-', '') and '-' in a_src[0] and '-' not in b_src[0],
      'A: %s | B: %s' % (a_src[0], b_src[0]))
check('consumer_and_station_data_are_byte_identical_in_both_inputs',
      (a_dir / 'Sources/gor/Playback/Consumer.swift').read_bytes() == (b_dir / 'Sources/gor/Playback/Consumer.swift').read_bytes()
      and (a_dir / 'docs/STATIONS.tsv').read_bytes() == (b_dir / 'docs/STATIONS.tsv').read_bytes(),
      'held still, so the name is the only variable')

ra, rb = transcript('a'), transcript('b')
check('run_a_matches_its_transcript', ra == (F / 'run-a.txt').read_text(encoding='utf-8'), 'A, same gate, same list shape')
check('run_b_matches_its_transcript', rb == (F / 'run-b.txt').read_text(encoding='utf-8'), 'B, same gate, same list shape')

fa = [l for l in ra.splitlines() if 'VIOLATION' in l]
fb = [l for l in rb.splitlines() if 'VIOLATION' in l]
check('a_reports_the_namesake_finding_alone_and_exits_1',
      len(fa) == 1 and 'F1:' in fa[0] and 'does not declare its namesake type Probe-Unit' in fa[0]
      and ra.rstrip().endswith('EXIT 1') and 'missing/inexact 4-line header' not in ra,
      'the header rule is satisfied here, so this is F1 alone')
check('b_passes_and_exits_0',
      fb == [] and 'check-structure: PASS' in rb and rb.rstrip().endswith('EXIT 0'),
      'the same file with a name Swift can also spell as a type')

check('the_rule_builds_its_expectation_from_the_file_name',
      'namesake type Probe-Unit' in fa[0] and 'struct ProbeUnit' in '\n'.join(a_src),
      'the declared type is ProbeUnit in both inputs; only the name it is compared against changes')

spec = (HERE / 'SPEC.md').read_text(encoding='utf-8')
check('the_card_claims_no_inventory',
      'does not claim how many files in the tree carry a hyphen' in spec,
      'the card is about the rule; the inventory is explicitly not claimed')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f1-namesake-hyphen checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
