#!/usr/bin/env python3
"""violation-classification: what the 972 violations are, and why the number is a property of gate + root + mode.

Every number below is recomputed from the recorded gate outputs shipped in this packet. Nothing is typed from memory:
the 972, the 968/4 split, the 3, the 616 rows, the 626 sum and the per-rule split are all read from the files.
"""
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'
G = F  # gate copies and recorded outputs both live in files/

PREFIX = 'check-structure: VIOLATION '
TOKENS = ('F1:', 'F2:', 'S2:', 'S4:', 'gate12:', 'vendor-drift:')
PLACEMENT = ('missing docs/STATIONS.tsv', 'missing STATIONS.tsv', 'unknown station',
             'root-level Swift must live', 'gor placement must be one level')

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


def classify(body):
    if body.startswith('header'):
        return 'header'
    for t in TOKENS:
        if body.startswith(t):
            return t.rstrip(':')
    if body.startswith('gorav'):
        return 'MANIFEST'
    for p in PLACEMENT:
        if body.startswith(p):
            return 'PLACEMENT'
    if body.startswith('nothing checked'):
        return 'NO-VALID-HEADERS'
    return 'UNCLASSIFIED'


def classify_file(path):
    total, counts, unc = 0, {}, []
    for line in pathlib.Path(path).read_text(encoding='utf-8').splitlines():
        if not line.startswith(PREFIX):
            continue
        total += 1
        cls = classify(line[len(PREFIX):])
        counts[cls] = counts.get(cls, 0) + 1
        if cls == 'UNCLASSIFIED':
            unc.append(line)
    return total, counts, unc


v5 = (G / 'check-structure-v5.sh').read_text(encoding='utf-8')
v6 = (G / 'check-structure-v6.sh').read_text(encoding='utf-8')

# 1. the 972, classified: every line in a class the gate that printed it knows
n_lat, lat_counts, lat_unc = classify_file(F / 'gate-out-latest-v5-normal.txt')
check('latest_v5_total_is_972', n_lat == 972, 'total=%d' % n_lat)
check('latest_v5_split_is_968_header_4_f1',
      lat_counts.get('header') == 968 and lat_counts.get('F1') == 4 and len(lat_counts) == 2,
      ' '.join('%s=%d' % (k, lat_counts[k]) for k in sorted(lat_counts)))
check('latest_v5_unclassified_is_zero', not lat_unc, 'unclassified=%d' % len(lat_unc))
check('latest_v5_classes_are_the_v5_gates_own',
      all(c in v5 for c in ('header:', 'F1:', 'F2:', 'S2:', 'S4:')),
      'v5 source carries header:/F1:/F2:/S2:/S4: rules')

# 2. the gate in the LATEST tree cannot answer a counts question at all
check('v5_has_no_counts_mode', 'counts_mode' not in v5 and '--counts' not in v5,
      'v5 is %d lines and has neither --counts nor rule_of' % len(v5.splitlines()))
check('v6_has_counts_mode', 'counts_mode' in v6 and 'rule_of' in v6,
      'v6 is %d lines and carries --counts, rule_of and count_key' % len(v6.splitlines()))

# 3. the same product tree under v6 in ordinary mode: three tree-level lines, no per-file checks
n_gor, gor_counts, gor_unc = classify_file(F / 'gate-out-gor-v6-normal.txt')
check('gor_v6_normal_is_3_and_skips_per_file_checks',
      n_gor == 3 and gor_counts.get('header', 0) == 0 and gor_counts.get('F1', 0) == 0 and not gor_unc,
      'total=%d %s' % (n_gor, ' '.join('%s=%d' % (k, gor_counts[k]) for k in sorted(gor_counts))))

# 4. the same tree in counts mode: 616 owned rows, 626 findings, every one mapped
rows = [l.split('\t') for l in (F / 'gate-out-gor-v6-counts.tsv').read_text(encoding='utf-8').splitlines() if l.strip()]
row_sum = sum(int(r[2]) for r in rows)
by_rule = {}
for r in rows:
    by_rule[r[1]] = by_rule.get(r[1], 0) + int(r[2])
check('gor_v6_counts_616_rows_sum_626', len(rows) == 616 and row_sum == 626,
      'rows=%d sum=%d' % (len(rows), row_sum))
check('gor_v6_counts_split',
      by_rule == {'HEADER': 394, 'F1': 152, 'F2': 48, 'S2': 23, 'PLACEMENT': 6, 'S4': 2, 'VENDOR-DRIFT': 1},
      ' '.join('%s=%d' % (k, by_rule[k]) for k in sorted(by_rule)))
check('gor_v6_counts_every_row_mapped', all(len(r) == 3 and r[1] for r in rows),
      'no INCOMPLETE line in the recorded output')

# 4b. the prose numbers: the rest of the header class, and the 394 that matches by coincidence
import collections as _c
_trees = _c.Counter()
for _l in (F / 'gate-out-latest-v5-normal.txt').read_text(encoding='utf-8').splitlines():
    if not _l.startswith(PREFIX):
        continue
    _b = _l[len(PREFIX):]
    if not _b.startswith('header'):
        continue
    _p = _b.split(': ')[-1].strip().replace('<LATEST>/', '')
    _trees['/'.join(_p.split('/')[:3])] += 1
_rest = _trees.get('header', 0)
_top5 = sum(c for _k, c in _trees.most_common(5))
_rest = 968 - _top5
check('header_rest_is_227', _rest == 227 and _trees.get('archive/gor/Packages') == 394,
      'top5=%d rest=%d packages=%d' % (_top5, _rest, _trees.get('archive/gor/Packages', 0)))
_h = _c.Counter()
for _r in rows:
    if _r[1] == 'HEADER':
        _top = 'Packages/' + _r[0].split('/')[1] if _r[0].startswith('Packages/') else _r[0].split('/')[0]
        _h[_top] += int(_r[2])
check('counts_header_is_368_packages_26_sources',
      _h.get('Packages/gorav') == 368 and _h.get('Sources') == 26 and sum(_h.values()) == 394,
      'packages=%d sources=%d total=%d' % (_h.get('Packages/gorav', 0), _h.get('Sources', 0), sum(_h.values())))
check('spec_states_the_coincidence',
      'not the same 394' in spec_text() if False else 'not the same 394' in (HERE / 'SPEC.md').read_text(encoding='utf-8'),
      'SPEC.md says the two 394s are not the same set')

# 5. one root, two modes, two numbers: 3 and 626, from the same gate
check('one_root_two_modes_two_numbers', n_gor == 3 and row_sum == 626,
      'v6 on <GOR>: ordinary mode says 3, counts mode says 626')

# 6. a line the gate does not print is counted, not dropped
t, c, u = classify_file(F / 'gate-out-gor-v6-normal.txt')
synthetic = classify('wibble: a rule this gate does not have')
check('unmapped_line_is_counted_not_dropped', synthetic == 'UNCLASSIFIED' and len(u) == 0,
      'synthetic line class=%s; recorded outputs unmapped=%d' % (synthetic, len(u)))

# 7. the one thing this packet cannot measure says so, in the card, next to the claim
spec = (HERE / 'SPEC.md').read_text(encoding='utf-8')
check('unmeasured_latest_counts_is_stated',
      'no counts figure exists for the LATEST tree' in spec
      and not (F / 'gate-out-latest-v6-counts.tsv').exists(),
      'SPEC.md carries the sentence and no such file is shipped')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS violation-classification checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
