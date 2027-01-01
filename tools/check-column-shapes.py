#!/usr/bin/env python3
"""Hold every DISPATCH.tsv row to the declared shape of the columns many gates read.

2027-01-01 (main): eleven columns are read by eleven or more scripts (docs/CELL-READERS.tsv). A
column read by that many gates is not a cell, it is a contract - so its shape is declared once in
docs/DISPATCH-COLUMN-SHAPES.tsv and every row is held to it here, in one test rather than eleven.

Why one test and not a run of every reader: fifty-one runs is not a test, it is a way of hiding
that there is none. The map says who reads a cell; this says what the cell may contain.

Usage:
  tools/check-column-shapes.py            # check docs/DISPATCH.tsv against the spec
  tools/check-column-shapes.py --spec F --tsv G
  tools/check-column-shapes.py --selftest
Exit 0 when every row matches, 1 when any does not, 2 when an input is missing.
"""
import hashlib
import io
import os
import re
import sys

SPEC = 'docs/DISPATCH-COLUMN-SHAPES.tsv'
TSV = 'docs/DISPATCH.tsv'
LEGACY = 'docs/DISPATCH-COLUMN-LEGACY.tsv'


def read_tsv(path):
    rows, header = [], None
    for raw in io.open(path, encoding='utf-8').read().split('\n'):
        if not raw.strip() or raw.startswith('#'):
            continue
        cells = raw.rstrip('\r').split('\t')
        if header is None:
            header = [c.strip() for c in cells]
            continue
        rows.append(dict(zip(header, cells)))
    return header, rows


def load_spec(path):
    _h, rows = read_tsv(path)
    spec = []
    for r in rows:
        kind = (r.get('kind') or '').strip()
        rule = (r.get('rule') or '').strip()
        if not kind or not rule:
            continue
        if kind == 'enum':
            if not rule.startswith('enum:'):
                raise SystemExit('COLUMN_SHAPES_BAD_SPEC %s: kind=enum but rule is not enum:...' % r.get('column'))
            leg = (r.get('legacy_rule') or '').strip()
            spec.append((r['column'].strip(), 'enum', [v.strip() for v in rule[5:].split(',') if v.strip()],
                         (r.get('empty_ok') or '').strip(), re.compile(leg) if leg else None))
        else:
            leg = (r.get('legacy_rule') or '').strip()
            spec.append((r['column'].strip(), kind, re.compile(rule), (r.get('empty_ok') or '').strip(),
                         re.compile(leg) if leg else None))
    return spec


def load_legacy(path):
    """Legacy values are bound to the row that had them at the base commit, not to a shape.

    2027-01-01 (main): `^packet=<hex> unnamed$` as a shape matches a row written tomorrow just as
    well as one written yesterday, so "counted, never written again" would hold only the counting
    half. The baseline is keyed by the sha256 of the row line as it stood at the base: a value is
    legacy only if THIS ROW carried it then. A new row using a legacy shape is a finding.
    """
    if not os.path.exists(path):
        return {}
    _h, rows = read_tsv(path)
    out = {}
    for r in rows:
        rh = (r.get('row_sha256') or '').strip()
        col = (r.get('column') or '').strip()
        if rh and col:
            out[(rh, col)] = (r.get('value') or '').strip()
    return out


def check(spec, tsv_path, legacy_path=None):
    header, rows = read_tsv(tsv_path)
    legacy_base = load_legacy(legacy_path or LEGACY)
    raw = [l for l in io.open(tsv_path, encoding='utf-8').read().split('\n')
           if l.strip() and not l.startswith('#')][1:]
    findings = []
    legacy = 0
    for n, r in enumerate(rows, start=2):
        rh = hashlib.sha256(raw[n - 2].encode('utf-8')).hexdigest() if n - 2 < len(raw) else ''
        for col, kind, rule, empty_ok, leg in spec:
            v = (r.get(col) or '').strip()
            if not v:
                if empty_ok == 'no':
                    findings.append('%s:%d %s is empty and may not be' % (tsv_path, n, col))
                continue
            if leg is not None and leg.match(v):
                if legacy_base.get((rh, col)) == v:
                    legacy += 1
                    continue
                findings.append('%s:%d %s=%r matches a legacy shape but this row did not carry it at '
                                'the base: legacy is a row at a commit, not a shape' % (tsv_path, n, col, v))
                continue
            if kind == 'enum':
                if v not in rule:
                    findings.append('%s:%d %s=%r is not in the declared vocabulary' % (tsv_path, n, col, v))
            elif not rule.match(v):
                findings.append('%s:%d %s=%r does not match the declared shape' % (tsv_path, n, col, v))
    return rows, findings, legacy


def selftest():
    import tempfile
    d = tempfile.mkdtemp()
    spec_p = os.path.join(d, 'S.tsv')
    tsv_p = os.path.join(d, 'D.tsv')
    io.open(spec_p, 'w', encoding='utf-8').write(
        'column\tkind\trule\tempty_ok\twriter\tmeaning\tlegacy\n'
        'card\ttext\t^[a-z0-9-]+$\tno\tdesk\tid\t\n'
        'status\tenum\tenum:landed,returned\tno\tdesk\tstate\t\n'
        'landing_commit\thex\t^[0-9a-f]{7,40}$\tyes\tdesk\tcommit\t\n')
    io.open(tsv_p, 'w', encoding='utf-8').write(
        'card\tstatus\tlanding_commit\na-1\tlanded\tabc1234\nb-2\treturned\t\n')
    legacy_p = os.path.join(d, 'LEG.tsv')
    io.open(legacy_p, 'w', encoding='utf-8').write('row_sha256\tcolumn\tvalue\n')
    ok_cases = True

    _rows, f, _leg = check(load_spec(spec_p), tsv_p)
    good = not f
    ok_cases = ok_cases and good
    print('%s a legal file passes (findings=%d)' % ('OK  ' if good else 'FAIL', len(f)))

    io.open(tsv_p, 'w', encoding='utf-8').write(
        'card\tstatus\tlanding_commit\na-1\tlanded\tabc1234\nb-2\tinvented\t\n')
    _rows, f, _leg = check(load_spec(spec_p), tsv_p)
    good = any('not in the declared vocabulary' in x for x in f)
    ok_cases = ok_cases and good
    print('%s a word outside the vocabulary is red (findings=%d)' % ('OK  ' if good else 'FAIL', len(f)))

    io.open(tsv_p, 'w', encoding='utf-8').write(
        'card\tstatus\tlanding_commit\na-1\tlanded\tabc1234\nb-2\treturned\tzzz\n')
    _rows, f, _leg = check(load_spec(spec_p), tsv_p)
    good = any('does not match the declared shape' in x for x in f)
    ok_cases = ok_cases and good
    print('%s a cell outside its declared shape is red (findings=%d)' % ('OK  ' if good else 'FAIL', len(f)))

    # the negative arm main asked for: take one legal word out of the declaration, the corpus must go red
    io.open(spec_p, 'w', encoding='utf-8').write(
        'column\tkind\trule\tempty_ok\twriter\tmeaning\tlegacy\n'
        'card\ttext\t^[a-z0-9-]+$\tno\tdesk\tid\t\n'
        'status\tenum\tenum:landed\tno\tdesk\tstate\t\n'
        'landing_commit\thex\t^[0-9a-f]{7,40}$\tyes\tdesk\tcommit\t\n')
    io.open(tsv_p, 'w', encoding='utf-8').write(
        'card\tstatus\tlanding_commit\na-1\tlanded\tabc1234\nb-2\treturned\t\n')
    _rows, f, _leg = check(load_spec(spec_p), tsv_p)
    good = any("status='returned'" in x for x in f)
    ok_cases = ok_cases and good
    print('%s removing a declared word reddens the row that uses it (findings=%d)'
          % ('OK  ' if good else 'FAIL', len(f)))

    # legacy is bound to a row at the base, not to a shape: the same value on a new row is red
    import hashlib as _h
    spec2 = os.path.join(d, 'S2.tsv')
    io.open(spec2, 'w', encoding='utf-8').write(
        'column\tkind\trule\tempty_ok\tlegacy_rule\twriter\tlegacy\tmeaning\n'
        'card\ttext\t^[a-z0-9-]+$\tno\t\tdesk\t\tid\n'
        'packet_commit\thex\t^[0-9a-f]{7,40}$\tyes\t^packet=[0-9a-f]{7,40} unnamed$\tcroupier\t\tcommit\n')
    old_row = 'a-1\tpacket=abc1234 unnamed'
    tsv2 = os.path.join(d, 'D2.tsv')
    io.open(tsv2, 'w', encoding='utf-8').write('card\tpacket_commit\n' + old_row + '\n')
    io.open(legacy_p, 'w', encoding='utf-8').write(
        'row_sha256\tcolumn\tvalue\n%s\tpacket_commit\tpacket=abc1234 unnamed\n'
        % _h.sha256(old_row.encode('utf-8')).hexdigest())
    _r, f, leg_n = check(load_spec(spec2), tsv2, legacy_p)
    good = not f and leg_n == 1
    ok_cases = ok_cases and good
    print('%s a legacy value on the row that carried it at the base passes as legacy (legacy=%d)'
          % ('OK  ' if good else 'FAIL', leg_n))

    new_row = 'b-2\tpacket=def5678 unnamed'
    io.open(tsv2, 'w', encoding='utf-8').write('card\tpacket_commit\n' + old_row + '\n' + new_row + '\n')
    _r, f, leg_n = check(load_spec(spec2), tsv2, legacy_p)
    good = any('did not carry it at the base' in x for x in f)
    ok_cases = ok_cases and good
    print('%s the same legacy shape on a NEW row is red (findings=%d)' % ('OK  ' if good else 'FAIL', len(f)))

    print('SELFTEST ' + ('OK' if ok_cases else 'FAIL'))
    return 0 if ok_cases else 1


def main(argv):
    if '--selftest' in argv:
        return selftest()
    spec_p = argv[argv.index('--spec') + 1] if '--spec' in argv else SPEC
    tsv_p = argv[argv.index('--tsv') + 1] if '--tsv' in argv else TSV
    for p in (spec_p, tsv_p):
        if not os.path.exists(p):
            print('COLUMN_SHAPES_MISSING %s' % p)
            return 2
    spec = load_spec(spec_p)
    rows, findings, legacy = check(spec, tsv_p)
    for f in findings:
        print(f)
    if findings:
        print('COLUMN_SHAPES_RED columns=%d rows=%d findings=%d legacy=%d'
              % (len(spec), len(rows), len(findings), legacy))
        return 1
    print('COLUMN_SHAPES_OK columns=%d rows=%d findings=0 legacy=%d' % (len(spec), len(rows), legacy))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
