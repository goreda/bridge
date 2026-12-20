#!/usr/bin/env python3
"""s2-engine-declared: what S2 should do when the header already declares the engine.

S2 fires 23 times on 20 files outside Sources/gor/Engine/. Twelve of those files declare `Engine: both` or `Engine: gorav`
on their own header line 4, and eight have no readable header at all. This measures what each candidate rule would do to
those 23 findings on this tree, so the choice is made against a number rather than a preference.

  A  exempt per declared engine   (gorav_import needs Engine: gorav|both, mpv_reference needs Engine: mpv|both)
  B  exempt on any declaration    (Engine: mpv|gorav|both exempts both rules)
  C  fire only when the header declares none
  D  keep S2 and make a declaration that disagrees with the code a header failure

Every count is recomputed here from the shipped violation list and per-file table.
"""
import collections
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


rows = [l.split('\t') for l in (F / 's2-files.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]
lines = [l for l in (F / 's2-violations.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
engine = {r[0]: r[1] for r in rows}


def rule_of(line):
    return 'gorav_import' if 'GorAV import outside Engine' in line else 'mpv_reference'


def path_of(line):
    return line.rsplit(': ', 1)[-1]


findings = [(rule_of(l), path_of(l)) for l in lines]
by_field = collections.Counter(engine[p] for _r, p in findings)

check('the_population_is_23_findings_on_20_files',
      len(findings) == 23 and len({p for _r, p in findings}) == 20,
      'findings=%d files=%d' % (len(findings), len({p for _r, p in findings})))
check('15_findings_are_on_files_that_declare_an_engine',
      sum(v for k, v in by_field.items() if k in ('both', 'gorav', 'mpv')) == 15,
      'declaring both=%d gorav=%d; unreadable=%d' % (by_field['both'], by_field['gorav'], by_field['unreadable']))

# A: per declared engine
a_kept = [(r, p) for r, p in findings
          if not ((r == 'gorav_import' and engine[p] in ('gorav', 'both'))
                  or (r == 'mpv_reference' and engine[p] in ('mpv', 'both')))]
# B: any declaration exempts
b_kept = [(r, p) for r, p in findings if engine[p] not in ('mpv', 'gorav', 'both')]
check('rule_A_clears_15_and_leaves_8',
      len(a_kept) == 8, 'remaining=%d' % len(a_kept))
check('rule_B_clears_the_same_15_on_this_tree',
      len(b_kept) == 8, 'remaining=%d, so A and B are indistinguishable here' % len(b_kept))

# every survivor under A or B is a file with no readable header
check('every_survivor_of_A_and_B_is_a_file_with_no_readable_header',
      all(engine[p] == 'unreadable' for _r, p in a_kept)
      and {p for _r, p in a_kept} == {p for _r, p in b_kept},
      'survivors: %d files, all unreadable' % len({p for _r, p in a_kept}))

# C: fire only when the header declares none
none_files = [r for r in rows if r[1] == 'none']
check('rule_C_would_fire_on_nothing_because_no_file_declares_none',
      len(none_files) == 0 and by_field['unreadable'] == 8,
      'files declaring Engine: none = %d; the 8 unreadable files fall to the header rule instead' % len(none_files))

# D: a declaration that disagrees with the code becomes a header failure
disagree = [r for r in rows if r[1] in ('both', 'gorav')]
check('rule_D_moves_12_files_from_S2_to_the_header_rule',
      len(disagree) == 12,
      '%d files declare an engine they then use' % len(disagree))

# the constraint that holds for every option: an exemption keyed on a field the file may omit cannot reach a file that omits it
check('no_option_reaches_the_8_unreadable_files',
      by_field['unreadable'] == 8 and all(engine[p] == 'unreadable' for _r, p in a_kept),
      'the 8 have no declaration, so a rule keyed on the declaration cannot evaluate them')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS s2-engine-declared checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
