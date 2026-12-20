#!/usr/bin/env python3
"""f2-token-false-positives: F2 fires 48 times, and 38 of those are the rule reading a name it was not written to police.

F2 forbids the tokens `Stub|Temp|Test|New|Old|V<n>|R<n>` and a numeric-date shape anywhere in a file name or a declared type
name. On the newer tree it fires 48 times across 41 files. Classified by what the matched name actually is:

  35  `Test` on a type inside a *-tests module - the tree's own naming convention
   5  `Test` on a test type that lives in a production directory
   3  `Temp` inside an ordinary word - `Temporal`, `Template`
   4  a real token in production: `Stub`, `V4`
   1  `Stub` inside a tests module

38 of the 48 are the first and third rows: a convention the tree states, and a substring. 10 are names the rule was written
for.
"""
import collections
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


lines = [l.strip() for l in (F / 'f2-violations.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
rows = [l.split('\t') for l in (F / 'f2-classified.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('token\t')]
gate = (F / 'check-structure.sh').read_text(encoding='utf-8')

# 1. the population
check('f2_fires_48_times_across_41_files',
      len(lines) == 48 and len({r[2] for r in rows}) == 41,
      'findings=%d files=%d' % (len(lines), len({r[2] for r in rows})))
by_class = collections.Counter(r[3] for r in rows)
check('the_classes_add_up',
      sum(by_class.values()) == 48
      and by_class['test_module_convention'] == 35
      and by_class['test_type_outside_a_tests_dir'] == 5
      and by_class['substring_in_a_word'] == 3
      and by_class['token_in_production'] == 4
      and by_class['token_in_a_tests_module'] == 1,
      ' '.join('%s=%d' % (k, by_class[k]) for k in sorted(by_class)))

# 2. the token list, from the gate itself
m = re.search(r"F2_TOKEN = re\.compile\(r'([^']+)'\)", gate)
pattern = m.group(1) if m else ''
check('the_token_list_is_read_from_the_gate',
      'Stub' in pattern and 'Temp' in pattern and 'Test' in pattern,
      'F2_TOKEN = %r' % pattern[:80])

# 3. the three substring hits are ordinary words
subs = [r for r in rows if r[3] == 'substring_in_a_word']
check('the_three_temp_hits_are_Temporal_and_Template',
      len(subs) == 3 and all(('Temporal' in r[1] or 'Template' in r[1]) for r in subs),
      ', '.join(r[1] for r in subs))
check('the_token_regex_matches_inside_a_longer_word',
      re.search(pattern, 'TemporalDepth') is not None and re.search(pattern, 'VRLookTemplate') is not None,
      'Temp matches TemporalDepth and VRLookTemplate with no word boundary in front')

# 4. the 35 are the tree's own convention
conv = [r for r in rows if r[3] == 'test_module_convention']
check('the_35_sit_in_modules_the_tree_names_tests',
      len(conv) == 35 and all(re.search(r'(^|/)[^/]*tests?/', r[2]) or r[2].split('/')[0].endswith(('tests', 'test'))
                              for r in conv),
      'every one lives under a directory whose name says tests')

# 5. the ten the rule was written for
real = [r for r in rows if r[3] in ('token_in_production', 'test_type_outside_a_tests_dir', 'token_in_a_tests_module')]
check('10_names_are_the_ones_the_rule_exists_for',
      len(real) == 10
      and any(r[1] == 'SoftwareStubDecoder' for r in real)
      and any(r[1] == 'PhotonV4Model' for r in real),
      'production Stub and V4 hits among them')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS f2-token-false-positives checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
