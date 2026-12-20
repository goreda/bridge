#!/usr/bin/env python3
"""stem-hyphen-defect: a file whose name contains a hyphen cannot pass the header rule, whatever its header says.

The header pattern is

    ^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\\.swift\\s*$

The topic group allows a hyphen (that was the fix carded earlier today). The file-stem group does not: letters, digits,
underscore, dot and plus only. So `// Playback/Probe-Unit.swift` never parses, the file is reported as having no 4-line
header, and the namesake rule then reports that it does not declare a type called `Probe-Unit` - a type it cannot declare,
because its type is `ProbeUnit`.

The control is the same file, same header, without the hyphen in the name: zero findings.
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


def run(root, listfile):
    p = subprocess.run(['sh', str(F / 'check-structure.sh'), '--changed-files', str(F / listfile), str(F / root)],
                       capture_output=True, text=True)
    return [l for l in p.stdout.splitlines() if 'VIOLATION' in l]


hyphen = run('fx-hyphen-name', 'l-hyphen.txt')
plain = run('fx-plain-name', 'l-plain.txt')

# 1. the pair: same content, one hyphen in the name
check('the_hyphen_name_produces_a_header_and_a_namesake_finding',
      len(hyphen) == 2
      and any('missing/inexact 4-line header' in l for l in hyphen)
      and any('does not declare its namesake type Probe-Unit' in l for l in hyphen),
      '%d findings: %s' % (len(hyphen), '; '.join(l.split('VIOLATION ')[1][:52] for l in hyphen)))
check('the_same_file_without_the_hyphen_has_no_findings',
      plain == [],
      '%d findings' % len(plain))

# 2. the pattern: topic allows the hyphen, the stem does not
gate = (F / 'check-structure.sh').read_text(encoding='utf-8')
m1 = re.search(r"m1 = re\.match\(r'(\^// [^']+)'", gate).group(1)
rx = re.compile(m1)
check('the_topic_group_allows_a_hyphen_and_the_stem_group_does_not',
      rx.match('// n6-native-tests/Probe.swift') is not None
      and rx.match('// Playback/Probe-Unit.swift') is None,
      'a hyphen in the topic parses; the same hyphen in the stem does not')
check('a_hyphenated_stem_is_rejected_while_a_plain_one_parses',
      rx.match('// Playback/Probe-Unit.swift') is None
      and rx.match('// Playback/ProbeUnit.swift') is not None,
      'the same header parses with the hyphen removed')

# 3. the population in the tree
hy = [p for p in GOR.rglob('*.swift') if '-' in p.name]
would_parse = []
for p in hy:
    first = p.read_text(errors='replace').split('\n', 1)[0]
    if rx.match(first) is None and re.match(r'^// [A-Za-z][A-Za-z0-9-]*/[A-Za-z0-9_.+-]+\.swift\s*$', first):
        would_parse.append(str(p.relative_to(GOR)))
check('five_files_in_the_tree_carry_a_hyphen_in_the_name',
      len(hy) == 5, 'files=%d' % len(hy))
check('two_of_them_have_a_header_that_would_parse_without_it',
      sorted(would_parse) == ['Sources/gor/App/AppDelegate-Menu.swift',
                              'Sources/gor/Controller/PPController-Crop.swift'],
      ', '.join(would_parse))
check('the_other_three_have_no_header_at_all_so_the_hyphen_is_not_their_only_defect',
      len(hy) - len(would_parse) == 3,
      '%d of the 5 carry no header, so this card measures the 2' % (len(hy) - len(would_parse)))

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS stem-hyphen-defect checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
