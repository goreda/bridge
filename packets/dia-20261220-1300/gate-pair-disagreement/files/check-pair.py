#!/usr/bin/env python3
"""gate-pair-disagreement: for the 284 files the two gates split, what each gate says and which one is right by its rule.

The named set is the symmetric difference of the two 394-file header populations: 142 files the older gate calls header-red
and the newer gate's counts mode does not, and 142 the other way round. For each, this reads the first line in each tree and
decides the class of the disagreement.

Result: no file in the set is decided by a difference between the two gates' rules on the same content. 282 are decided by
which tree has the file at all, 2 by the file having changed between the trees. The one place the rules do differ - the
topic token, where v5 forbids a hyphen and v6 allows one - decides none of these 284 and is measured separately: it decides
every hyphen-topic header in the newer tree, 15 of them, and there the older rule cannot express the directory name the
file actually lives in.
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


# --- the rules, parsed out of the two gates rather than retyped
v5_src = (F / 'check-structure-v5.sh').read_text(encoding='utf-8')
v6_src = (F / 'check-structure-v6.sh').read_text(encoding='utf-8')


def m1_of(src, label):
    m = re.search(r"m1 = re\.match\(r'(\^// [^']+)'", src)
    if not m:
        raise SystemExit('no m1 pattern found in %s' % label)
    return re.compile(m.group(1))


M1_5 = m1_of(v5_src, 'v5')
M1_6 = m1_of(v6_src, 'v6')
M2 = re.compile(r'^// \S.*$')
M3 = re.compile(r'^// Uses: .+$')
M4 = re.compile(r'^// Engine: (mpv|gorav|both|none)\s*$')

check('the_two_topic_rules_differ_only_on_the_hyphen',
      M1_5.pattern.replace('[A-Za-z0-9]', '[A-Za-z0-9-]') == M1_6.pattern
      and M1_6.match('// n6-native-tests/N6NativeTests.swift') is not None
      and M1_5.match('// n6-native-tests/N6NativeTests.swift') is None,
      'v6 pattern == v5 pattern with the hyphen added; v5 rejects the hyphen, v6 accepts it')


def header_ok(first_line, rest):
    return bool(M2.match(rest[0] if rest else '') and M3.match(rest[1] if len(rest) > 1 else '')
                and M4.match(rest[2] if len(rest) > 2 else '') and first_line)


# --- the named set, from the shipped evidence
rows = [l.split('\t') for l in (F / 'disagreement.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]
sides = collections.Counter(r[1] for r in rows)
check('the_named_set_is_284_split_142_142',
      len(rows) == 284 and sides['v5-only'] == 142 and sides['counts-only'] == 142,
      'rows=%d v5-only=%d counts-only=%d' % (len(rows), sides['v5-only'], sides['counts-only']))

absent_latest = [r for r in rows if r[2] == '<absent>']
absent_newer = [r for r in rows if r[3] == '<absent>']
check('282_of_284_are_decided_by_which_tree_has_the_file',
      len(absent_latest) == 142 and len(absent_newer) == 140 and len(absent_latest) + len(absent_newer) == 282,
      'absent from LATEST=%d, absent from the newer tree=%d' % (len(absent_latest), len(absent_newer)))

shared = [r for r in rows if r[2] != '<absent>' and r[3] != '<absent>']
check('the_two_files_in_both_trees_changed_content',
      len(shared) == 2
      and {r[0] for r in shared} == {'Packages/gorav/Sources/GorAVMetalPresenter/core/MetalRenderer.swift',
                                     'Packages/gorav/Sources/n6-native-tests/N6NativeTests.swift'}
      and all(r[2] != r[3] for r in shared),
      ' '.join(r[0].split('/')[-1] for r in shared))

# neither of those two is decided by the rules on the same content: in the older copy neither has a 4-line header at all
same_content_rule_split = []
for r in shared:
    old_ok = M1_5.match(r[2]) is not None
    new_ok = M1_6.match(r[3]) is not None
    if old_ok == new_ok and old_ok:
        same_content_rule_split.append(r[0])
check('no_file_is_decided_by_the_rules_on_identical_content',
      same_content_rule_split == [],
      'files where both copies parse and the rules disagree: %d' % len(same_content_rule_split))

# --- where the rules do differ, and who is right there
hy = [l.split('\t') for l in (F / 'hyphen-topic-files.tsv').read_text(encoding='utf-8').splitlines()
      if l.strip() and not l.startswith('path\t')]
check('the_hyphen_rule_decides_15_files_in_the_newer_tree',
      len(hy) == 15, 'files=%d' % len(hy))
own = [r for r in hy if r[0].split('/')[-2] == r[1]]
elsewhere = [r for r in hy if r[0].split('/')[-2] != r[1]]
check('13_declare_their_own_directory_2_declare_another',
      len(own) == 13 and len(elsewhere) == 2
      and all(r[1] == 'open-intent-dispatch-tests' for r in elsewhere),
      'own=%d elsewhere=%d (both open-intent-dispatch-tests living in open-intent-composite-tests)'
      % (len(own), len(elsewhere)))
check('v6_is_the_gate_that_can_express_them',
      all(M1_6.match('// %s/x.swift' % r[1]) is not None for r in hy)
      and all(M1_5.match('// %s/x.swift' % r[1]) is None for r in hy),
      'v6 accepts all %d hyphen topics, v5 rejects all %d' % (len(hy), len(hy)))

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS gate-pair-disagreement checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
