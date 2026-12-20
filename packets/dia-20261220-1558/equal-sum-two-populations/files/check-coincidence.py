#!/usr/bin/env python3
"""equal-sum-two-populations: two gates report 394 header findings on different sets of files.

v5 in ordinary mode on the LATEST root reports 968 header violations, 394 of them under archive/gor/Packages. v6 in counts
mode on the archive/gor root reports 394 HEADER findings, 368 under Packages/gorav and 26 under Sources/gor. The two 394s
are equal and the sets are not: they share 252 files and each has 142 the other does not.

Every number is recomputed here from the two recorded outputs shipped in files/.
"""
import collections
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def strip_archive(p):
    return p.split('archive/gor/', 1)[1] if 'archive/gor/' in p else p


def tree_of(p):
    parts = p.split('/')
    if parts[:2] == ['archive', 'gor'] and len(parts) > 2:
        return '/'.join(parts[:3])
    return '/'.join(parts[:3]) if parts[0] in ('Sources', 'Tests', 'Packages') else parts[0]


# --- v5 ordinary mode: the header population and its Packages slice
v5_paths = [l for l in (F / 'v5-header-paths.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
v5_by_tree = collections.Counter(tree_of(p) for p in v5_paths)
v5_packages = {strip_archive(p) for p in v5_paths if strip_archive(p).startswith('archive/gor/Packages')
               or strip_archive(p).startswith('Packages')}

# --- v6 counts mode: the HEADER class and its two populations
counts_rows = [l.split('\t') for l in (F / 'gor-v6-counts.tsv').read_text(encoding='utf-8').splitlines() if l.strip()]
header_rows = [r for r in counts_rows if r[1] == 'HEADER']
header_by_top = collections.Counter()
header_files = set()
for r in header_rows:
    p = r[0]
    header_files.add(p)
    top = 'Packages/' + p.split('/')[1] if p.startswith('Packages/') else p.split('/')[0]
    header_by_top[top] += int(r[2])

check('v5_header_population_is_968', len(v5_paths) == 968, 'lines=%d' % len(v5_paths))
check('v5_packages_slice_is_394',
      v5_by_tree.get('archive/gor/Packages') == 394 and len(v5_packages) == 394,
      'archive/gor/Packages=%d' % v5_by_tree.get('archive/gor/Packages', 0))
check('counts_header_is_394_split_368_26',
      sum(header_by_top.values()) == 394 and header_by_top.get('Packages/gorav') == 368
      and header_by_top.get('Sources') == 26,
      ' '.join('%s=%d' % (k, header_by_top[k]) for k in sorted(header_by_top)))
check('counts_header_rows_are_394_files',
      len(header_files) == 394 and all(r[2] == '1' for r in header_rows),
      'rows=%d files=%d' % (len(header_rows), len(header_files)))

# --- the equality, and the disagreement inside it
both = v5_packages & header_files
v5_only = v5_packages - header_files
counts_only = header_files - v5_packages
check('the_two_totals_are_equal', len(v5_packages) == sum(header_by_top.values()) == 394,
      'v5 Packages=%d counts HEADER=%d' % (len(v5_packages), sum(header_by_top.values())))
check('the_sets_are_not_equal',
      len(both) == 252 and len(v5_only) == 142 and len(counts_only) == 142,
      'shared=%d v5_only=%d counts_only=%d' % (len(both), len(v5_only), len(counts_only)))
check('each_side_names_files_the_other_does_not',
      'Packages/gorav/Sources/GorAVMetalPresenter/core/MetalRenderer.swift' in v5_only
      and 'Packages/gorav/Sources/BridgeDemux/Cursor.swift' in counts_only,
      'v5 only e.g. MetalRenderer.swift; counts only e.g. BridgeDemux/Cursor.swift')

check('the_disagreement_is_284_files',
      len(v5_only) + len(counts_only) == 284,
      'symmetric difference=%d' % (len(v5_only) + len(counts_only)))

# --- the same word on both sides, which is why the sums get compared
labels = [l.split('\t') for l in (F / 'labels.tsv').read_text(encoding='utf-8').splitlines()
          if l.strip() and not l.startswith('side\t')]
check('both_sides_call_it_header',
      len(labels) == 2 and all('header' in l[1].lower() for l in labels)
      and labels[0][0] == 'v5' and labels[1][0] == 'v6',
      'v5 label %r, v6 label %r' % (labels[0][1][:52], labels[1][1]))

# --- HEADER is one class of seven; 394 + 232 = 626
by_rule = collections.Counter()
for r in counts_rows:
    by_rule[r[1]] += int(r[2])
check('header_is_one_class_of_seven_and_the_sums_close',
      by_rule['HEADER'] == 394 and sum(by_rule.values()) == 626
      and sum(v for k, v in by_rule.items() if k != 'HEADER') == 232,
      ' '.join('%s=%d' % (k, by_rule[k]) for k in sorted(by_rule)))

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS equal-sum-two-populations checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
