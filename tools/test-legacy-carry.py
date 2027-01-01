#!/usr/bin/env python3
"""test-legacy-carry.py - a writer that moves a row must carry that row's legacy cells, and may never mint one.

Why this exists (2027-01-01, main): binding a legacy value to the row that carried it at the base is right for a
person and a trap for a tool. Three writers rewrite ledger rows in place and all of them aim at rows that carry
legacy cells. Measured before the fix: one landing write on a legacy row reddened the column gate for a reason
unrelated to the landing, and a wrong red ends trust in the gate. The fix is here, in the writer, so the gate is
not loosened by a line.

Arms: (1) a value that normalizes losslessly is brought to the declared shape; (2) a value that cannot be
normalized keeps its legacy binding, moved to the new line, and the count does not grow; (3) a row that had no
binding gets none - a writer cannot mint an exemption.
"""
import io
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clearance_state as cs  # noqa: E402


def fixture(d):
    """The rules are the repo's own declared ones, not a copy: a test that writes its own spec tests nothing."""
    return os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                        'docs', 'DISPATCH-COLUMN-SHAPES.tsv')


def main():
    d = tempfile.mkdtemp()
    spec = fixture(d)
    head = 'card\tpacket_commit\tdispatched_at'
    ok = True

    def run(old_rows, new_rows, base_entries, tag):
        legacy = os.path.join(d, 'LEG.tsv')
        io.open(legacy, 'w', encoding='utf-8').write('row_sha256\tcolumn\tvalue\n' + base_entries)
        out, rep = cs.carry_legacy([head] + old_rows, [head] + new_rows, legacy, spec)
        left = cs.load_legacy(legacy)
        return out, rep, left

    import hashlib
    h = lambda s: hashlib.sha256(s.encode('utf-8')).hexdigest()

    old = 'a-1\tpacket=abc1234 unnamed\t2026-12-20T03:21:00+0300'
    new = 'a-1\tpacket=abc1234 unnamed\t2026-12-20T03:21:00+0300\tchanged'
    out, rep, left = run([old], [new], '%s\tpacket_commit\tpacket=abc1234 unnamed\n' % h(old), 'normalize')
    good = rep['normalized'] == 1 and not left and 'packet_commit=packet=abc1234 unnamed->abc1234' in cs.legacy_report('T', rep)
    ok = ok and good
    print('%s a legacy packet prose normalizes to the commit it names, and its binding is spent'
          % ('OK  ' if good else 'FAIL'))

    old2 = 'b-2\tno-packet: the cut was in a message\t2026-12-23'
    new2 = 'b-2\tno-packet: the cut was in a message\t2026-12-23\tchanged'
    out, rep, left = run([old2], [new2], '%s\tpacket_commit\tno-packet: the cut was in a message\n' % h(old2), 'carry')
    good = rep['carried'] == 1 and len(left) == 1 and (h(new2), 'packet_commit') in left
    ok = ok and good
    print('%s a value that cannot be normalized keeps its binding, moved to the new line (count=%d)'
          % ('OK  ' if good else 'FAIL', len(left)))

    old3 = 'c-3\tdeadbeefcafe\t2027-01-01T00:00:00+03:00'
    new3 = 'c-3\tdeadbeefcafe\t2027-01-01T00:00:00+03:00\tchanged'
    out, rep, left = run([old3], [new3], '', 'mint')
    good = rep['normalized'] == 0 and rep['carried'] == 0 and not left
    ok = ok and good
    print('%s a row that had no binding gets none: a writer cannot mint an exemption' % ('OK  ' if good else 'FAIL'))

    print('SELFTEST ' + ('OK' if ok else 'FAIL'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
