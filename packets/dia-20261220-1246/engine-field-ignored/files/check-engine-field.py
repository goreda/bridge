#!/usr/bin/env python3
"""engine-field-ignored: the gate requires an Engine declaration on line 4, then never reads what it declares.

Every file under Sources/gor/<Station>/ must carry a 4-line header whose fourth line is `// Engine: mpv|gorav|both|none`.
The value is parsed into m4 and used for one thing: whether the header is well formed. It is never compared to anything.

Meanwhile the S2 rule says only Engine talks to an engine, and fires on any mpv identifier or GorAV import outside
Sources/gor/Engine/. On the newer tree it fires 23 times across 20 files: 12 of those files declare `Engine: both` or
`Engine: gorav` in their own header - the rule that reads the declaration and the rule that polices the behavior never meet.

Numbers below are recomputed from the shipped violation list and the shipped per-file table.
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


lines = [l for l in (F / 's2-violations.txt').read_text(encoding='utf-8').splitlines() if l.strip()]
rows = [l.split('\t') for l in (F / 's2-files.tsv').read_text(encoding='utf-8').splitlines()
        if l.strip() and not l.startswith('path\t')]

# 1. the two rules inside S2
by_rule = collections.Counter()
for l in lines:
    if 'GorAV import outside Engine' in l:
        by_rule['gorav_import'] += 1
    elif 'mpv reference outside Engine' in l:
        by_rule['mpv_reference'] += 1
files_by_rule = collections.Counter(r[4] for r in rows)
check('the_23_s2_findings_are_13_gorav_imports_and_10_mpv_references',
      len(lines) == 23 and by_rule['gorav_import'] == 13 and by_rule['mpv_reference'] == 10,
      'lines=%d gorav_import=%d mpv_reference=%d' % (len(lines), by_rule['gorav_import'], by_rule['mpv_reference']))
check('they_sit_on_20_files_and_3_carry_both_rules',
      len(rows) == 20 and files_by_rule['gorav_import'] == 10 and files_by_rule['mpv_reference'] == 7
      and files_by_rule['gorav_import+mpv_reference'] == 3,
      'files=%d gorav=%d mpv=%d both=%d' % (len(rows), files_by_rule['gorav_import'],
                                           files_by_rule['mpv_reference'],
                                           files_by_rule['gorav_import+mpv_reference']))

# 2. what those files declare about themselves
decl = collections.Counter(r[1] for r in rows)
check('12_of_the_20_declare_they_talk_to_an_engine',
      decl['both'] == 10 and decl['gorav'] == 2,
      'Engine: both=%d gorav=%d (total %d)' % (decl['both'], decl['gorav'], decl['both'] + decl['gorav']))
check('8_have_no_readable_engine_line_at_all',
      decl['unreadable'] == 8,
      'unreadable=%d' % decl['unreadable'])
check('the_12_are_flagged_for_the_thing_their_header_declares',
      all(r[4] for r in rows if r[1] in ('both', 'gorav')),
      'every one of the 12 carries at least one S2 finding')

# 3. the field is parsed and never read
gate = (F / 'check-structure.sh').read_text(encoding='utf-8')
m4_lines = [l for l in gate.splitlines() if 'm4' in l]
check('the_gate_parses_m4_and_only_uses_it_for_header_form',
      any('m4 = re.match' in l for l in m4_lines)
      and any('hdr_ok = bool(' in l and 'm4' in l for l in m4_lines)
      and not any('.group(1)' in l and 'm4' in l for l in m4_lines),
      'm4 appears %d times: the match, the header-form test, and nothing that reads its value' % len(m4_lines))

# 4. the biggest single case
big = max(rows, key=lambda r: int(r[2]))
check('the_largest_single_case_is_playback_MPV_swift',
      big[0].endswith('Playback/MPV.swift') and int(big[2]) == 85 and big[1] == 'both',
      '%s declares Engine: %s and carries %s mpv identifiers' % (big[0], big[1], big[2]))

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS engine-field-ignored checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
