#!/usr/bin/env python3
# in2-facade-routed-kind-cell: what the two extracts say about one call site, and nothing beyond them.
import sys
from pathlib import Path

root = Path(sys.argv[1])
routed = (root / 'files/routed-speed.tsv').read_text(encoding='utf-8').splitlines()
inv = (root / 'files/inventory-speed.tsv').read_text(encoding='utf-8').splitlines()

def cells(line): return line.split('\t')
def norm(p): return p[len('archive/gor/'):] if p.startswith('archive/gor/') else p
rrows = {c[3]: c for c in (cells(l) for l in routed[1:] if l.strip())}
irows = {norm(c[2]): c for c in (cells(l) for l in inv[1:] if l.strip())}

checks = []
def check(name, ok, detail=''):
    checks.append((name, ok, detail))

SITE = 'Sources/gor/UI/MenuActions.swift:'
check('routed_has_five_speed_sites', len(rrows) == 5 and set(rrows) == {SITE + n for n in ('249', '250', '251', '252', '253')},
      'five routed rows at :249-:253 (%d found)' % len(rrows))
check('routed_operation_is_mutate_at_all_five', all(r[2] == 'property-mutate' for r in rrows.values()),
      'the operation cell reads property-mutate for all five')
check('routed_kind_cell_empty_at_253', rrows[SITE + '253'][1] == '',
      ':253 carries no inventory_type')
check('routed_kind_cell_set_at_250', rrows[SITE + '250'][1] == 'property-set',
      ':250 carries property-set in the same column')
check('inventory_set_at_253_number', irows[SITE + '253'][0] == 'property-set' and irows[SITE + '253'][3] == 'number',
      'the inventory row at :253 is property-set, number-valued')
check('inventory_mutate_at_249_252', all(irows[SITE + n][0] == 'property-mutate' for n in ('249', '250', '251', '252')),
      ':249-:252 are property-mutate on the inventory side')

passed = sum(1 for _n, ok, _d in checks if ok)
for name, ok, detail in checks:
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
print('CHECKS in2-facade-routed-kind-cell checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
