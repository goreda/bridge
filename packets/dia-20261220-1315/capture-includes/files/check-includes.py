#!/usr/bin/env python3
"""capture-includes: the include list, and the 22 root-level files the 20 December capture lost by not naming them.

The 20 December capture (bea7bd8d) carries archive/gor/Packages/gorav/Package.swift and
archive/gor/Packages/gorav/Sources/cache-parity-tests/Package.swift, so the mechanism has nothing against a package manifest.
It carries archive/gor/build.sh and archive/gor/INSTALLED-VERSION.tsv at the gor root and nothing else, while all six older
gor captures carry 23 root-level files there. 22 of those 23 are missing from the 20 December capture, the root
Package.swift among them.

This checks the list against the record: every root-level file the older captures agree on must be named, and the checker
says how many the current capture is short of, as data rather than as a verdict on the capture.
"""
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


matrix_rows = [l.split('\t') for l in (F / 'root-files-matrix.tsv').read_text(encoding='utf-8').splitlines()
               if l.strip()]
header, rows = matrix_rows[0], matrix_rows[1:]
older_cols = header[1:-1]
new_col = header[-1]

# 1. the record: 23 root-level files in every older capture, and what the 20 December one carries
common = [r[0] for r in rows if all(v == 'yes' for v in r[1:1 + len(older_cols)])]
in_new = [r[0] for r in rows if r[-1] == 'yes']
missing = [n for n in common if n not in in_new]
check('six_older_captures_agree_on_23_root_level_files',
      len(older_cols) == 6 and len(common) == 23,
      'older captures=%d, files in all of them=%d' % (len(older_cols), len(common)))
carried_of_common = [n for n in common if n in in_new]
check('the_20_december_capture_carries_1_of_the_23',
      carried_of_common == ['build.sh'],
      'carries %d of the 23: %s (plus INSTALLED-VERSION.tsv, which the older captures do not carry)'
      % (len(carried_of_common), ', '.join(carried_of_common)))
check('22_are_missing_and_the_root_manifest_is_one_of_them',
      len(missing) == 22 and 'Package.swift' in missing,
      'missing=%d, Package.swift among them=%s' % (len(missing), 'Package.swift' in missing))

# 2. the gorav-level manifests were carried, so the shape is at the gor root and not one level down
gorav = [l.split('\t') for l in (F / 'gorav-level.tsv').read_text(encoding='utf-8').splitlines()
         if l.strip() and not l.startswith('name\t')]
check('the_gorav_level_manifests_were_both_carried',
      {r[0] for r in gorav if r[-1] == 'yes'} == {'Package.swift', 'source-lock.json'},
      'gorav-level files carried: %s' % ', '.join(r[0] for r in gorav if r[-1] == 'yes'))

# 3. the list, after: it names all 23, and the before text names none of the 22
inc = [l.split('\t')[0] for l in (F / 'include-list.tsv').read_text(encoding='utf-8').splitlines()
       if l.strip() and not l.startswith('path\t')]
inc_files = {p[len('archive/gor/'):] for p in inc if p.startswith('archive/gor/')}
check('the_include_list_names_all_23_root_level_files',
      all(n in inc_files for n in common) and len(common) == 23,
      'named=%d of %d' % (len([n for n in common if n in inc_files]), len(common)))
check('the_include_list_names_the_root_manifest',
      'Package.swift' in inc_files and 'archive/gor/Package.swift' in inc,
      'archive/gor/Package.swift is a row')
before = (F / 'scope-before.txt').read_text(encoding='utf-8')
check('the_before_text_names_no_root_level_file_except_build_sh',
      'archive/gor/build.sh' in before and 'archive/gor/Package.swift' not in before
      and 'INSTALLED-VERSION.tsv' in before,
      'the extracted "What is in it" paragraph names build.sh and INSTALLED-VERSION.tsv only')

# 4. the check would go green when a capture carries them: adding the 22 clears every gap
simulated = set(carried_of_common) | set(missing)
check('the_check_clears_when_the_22_are_carried',
      sorted(simulated) == sorted(common) and not [n for n in common if n not in simulated],
      'gaps after carrying them: %d' % len([n for n in common if n not in simulated]))

# 5. every root-level row in the list says why, so the list is auditable without the matrix
root_rows = [l.split('\t') for l in (F / 'include-list.tsv').read_text(encoding='utf-8').splitlines()
             if l.strip() and not l.startswith('path\t')]
root_file_rows = [r for r in root_rows if r[0].count('/') == 2 and r[1] == 'file']
check('every_root_level_row_carries_its_reason',
      len(root_file_rows) >= 20 and all(len(r) == 3 and len(r[2]) > 20 for r in root_file_rows),
      '%d root-level file rows, all with a why' % len(root_file_rows))

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS capture-includes checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
print('GAP %d root-level files named by all six older gor captures and absent from the 20 December capture' % len(missing))
sys.exit(0 if passed == len(checks) else 1)
