#!/usr/bin/env python3
"""routed-table-stale-paths: 97 of the routed table's 159 call sites address a path that does not exist at the snapshot ref.

The table names each site as `Sources/gor/<Station>/<File>.swift:<line>`. At the newer snapshot 62 of those paths exist as
written, 87 resolve to exactly one file elsewhere in the tree by file name, and 10 name a file that is not in the tree at all.

The 87 are not a coincidence of names: the stale station components map consistently - UI to App (67), Player to Controller
(20) - which is what a directory rename looks like when the table was generated before it.
"""
import collections
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


rows = [l.split('\t') for l in (F / 'routed-resolved.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('name\t')]

by = collections.Counter(r[7] for r in rows)
check('the_table_has_159_rows', len(rows) == 159, 'rows=%d' % len(rows))
check('62_paths_exist_as_written_87_resolve_by_name_10_are_absent',
      by['as_written'] == 62 and by['unique_basename'] == 87 and by['not_in_tree'] == 10,
      ' '.join('%s=%d' % (k, by[k]) for k in sorted(by)))
check('no_path_resolves_to_more_than_one_file',
      by['ambiguous_basename'] == 0,
      'ambiguous=%d' % by['ambiguous_basename'])

stale = collections.Counter(r[3].split('/')[2] for r in rows if r[5] == 'no')
check('the_stale_stations_are_UI_Player_Engine_Stereo_Camera',
      stale['UI'] == 67 and stale['Player'] == 22 and stale['Engine'] == 5
      and stale['Stereo'] == 2 and stale['Camera'] == 1,
      ' '.join('%s=%d' % (k, stale[k]) for k in sorted(stale)))

mapping = collections.Counter()
for r in rows:
    if r[7] == 'unique_basename':
        mapping[(r[3].split('/')[2], r[6].split('/')[2])] += 1
check('the_resolved_ones_map_UI_to_App_and_Player_to_Controller',
      mapping[('UI', 'App')] == 67 and mapping[('Player', 'Controller')] == 20,
      'UI->App %d, Player->Controller %d' % (mapping[('UI', 'App')], mapping[('Player', 'Controller')]))

check('the_single_conflict_row_is_one_of_the_stale_ones',
      any(r[0] == 'speed' and r[3].endswith(':250') and r[5] == 'no' for r in rows),
      'the speed row at :250 addresses a path that does not exist, which is why its type cell could not be checked')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS routed-table-stale-paths checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
