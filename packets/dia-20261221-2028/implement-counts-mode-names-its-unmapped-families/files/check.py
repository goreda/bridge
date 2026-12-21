#!/usr/bin/env python3
"""gate-counts-key-coverage: what --counts can count, and what it refuses to.

The gate has two output modes over the same tree, and they disagree on purpose: ordinary mode reports repository-level
lines, --counts emits (path, rule, count) rows. The row key comes from count_key, which maps a violation's message to a
rule; anything it cannot map is printed as COUNTS INCOMPLETE and the mode exits 1 rather than silently dropping it.

This card measures the coverage of that map against every violation the gate can emit, and pins the two facts that make
the map sound: gate 12's families cannot occur in counts mode (g12 is off there by construction), and the "nothing
checked" state is mapped explicitly instead of refused.
"""
import re
import sys
from pathlib import Path

host = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / 'gate.sh'
if not host.is_file():
    print('REFUSED no gate at %s' % host)
    print('CHECKS gate-counts-key-coverage checks=1 pass=0 fail=1')
    sys.exit(1)
src = host.read_text(encoding='utf-8', errors='replace')
fails = 0
checks = 0


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


def rule_of(v):
    if v.startswith('header station mismatch') or v.startswith('header topic mismatch'):
        return 'PLACEMENT'
    if v.startswith('header'):
        return 'HEADER'
    if v.startswith('gor placement') or v.startswith('unknown station') or v.startswith('root-level Swift must live'):
        return 'PLACEMENT'
    if v.startswith('missing docs/STATIONS.tsv') or v.startswith('missing STATIONS.tsv'):
        return 'PLACEMENT'
    for t in ('F1', 'F2', 'S2', 'S4'):
        if v.startswith(t + ':'):
            return t
    return None


def count_key(v):
    if v.startswith('nothing checked'):
        return 'NO-VALID-HEADERS'
    r = rule_of(v)
    if r:
        return r
    if (v.startswith('gorav ') and ' in ' in v) or v.startswith('gorav manifest'):
        return 'MANIFEST'
    if v.startswith('vendor-drift'):
        return 'VENDOR-DRIFT'
    return None


families = sorted(set(re.findall(r"viol\(f?'([^']*)'", src)))
check('the_gate_emits_forty_distinct_violation_families', len(families) == 40, 'families=%d' % len(families))

check('counts_mode_turns_gate_12_off',
      'g12 = is_gor and files_list is None and not counts_mode' in src,
      'gate 12 families are unreachable in counts mode because g12 is false there')

gate12 = [f for f in families if f.startswith('gate12:')]
check('gate_12_contributes_nine_families_and_rule_of_maps_none_of_them',
      len(gate12) == 9 and all(rule_of(f) is None for f in gate12),
      'families=%d' % len(gate12))

unmapped = [f for f in families if count_key(f) is None]
two = ['unevaluated file (read error: {type(e).__name__}): {f}', 'unevaluated path (walk error): {_we}']
check('the_unmapped_families_are_the_two_unevaluated_and_the_nine_gate_12',
      sorted(unmapped) == sorted(two + gate12),
      'unmapped=%d: %d gate 12 and %d unevaluated' % (len(unmapped), len(gate12), len(two)))

ck_start = src.index('def count_key(')
ck_end = src.index('if counts_mode:', ck_start)
ck_body = src[ck_start:ck_end]
check('nothing_checked_is_mapped_instead_of_refused',
      "if v.startswith('nothing checked'):" in ck_body and "'NO-VALID-HEADERS'" in ck_body,
      'inside count_key itself, not in the files-mode filter that repeats the same test')

check('an_unmapped_family_refuses_the_mode',
      'COUNTS INCOMPLETE' in src and re.search(r'if incomplete:.*?sys\.exit\(1\)', src, re.S) is not None,
      'the mode exits 1 rather than counting what it could not place')

owned = [f for f in families if not f.startswith(('unevaluated', 'gate12:'))]
check('every_family_that_can_reach_counts_mode_maps_to_a_rule',
      len(owned) == 29 and all(count_key(f) is not None for f in owned),
      'owned families=%d, all mapped; the eleven that are not are the nine gate 12 families counts mode cannot emit '
      'and the two it refuses on' % len(owned))

print('CHECKS gate-counts-key-coverage checks=%d pass=%d fail=%d' % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
