#!/usr/bin/env python3
"""The debt writer re-keys a moved entry and refuses to invent one - both arms must be able to go red.

Main, 2026-12-31 12:28: (a) add the writer, call it in the same commit, prove it with two arms:
  1. an APPROVED cell rewrite must NOT become a new fault;
  2. a genuinely unresolved NEW return must STILL be a fault, even when the writer was run for the approved row.
Without arm 2 the writer is a bypass - "write the debt, the gate goes quiet" - so this test builds both rows in one
fixture and shows the writer's own refusal line for the second.

Fixture: a ledger with two rows that have no dispatched_at (the branch keyed by digest(packet_commit|card_file)), a debt
file that already carries the first card under an OLD digest, and a second card the debt file has never seen.
"""
from __future__ import annotations

import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, 'check-returned-has-a-return.py')
HDR = ['card', 'status', 'dispatched_at', 'packet_commit', 'card_file', 'verdict_source', 'receipt']
fails = 0
CHECKS = [0]


def dg(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()


def arm(name, ok, detail=''):
    global fails
    CHECKS[0] += 1
    print(('OK   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + detail))
    if not ok:
        fails += 1


def build(root, old_digest_for_a):
    d = os.path.join(root)
    os.makedirs(os.path.join(d, 'docs'), exist_ok=True)
    os.makedirs(os.path.join(d, 'tools'), exist_ok=True)
    os.makedirs(os.path.join(d, 'returns'), exist_ok=True)
    rows = [
        '\t'.join(['row-a', 'cut', '', 'a' * 40, 'docs/cards/a.md', '', '']),
        '\t'.join(['row-b', 'cut', '', 'b' * 40, 'docs/cards/b.md', '', '']),
    ]
    open(os.path.join(d, 'docs', 'DISPATCH.tsv'), 'w', encoding='utf-8').write('\t'.join(HDR) + '\n' + '\n'.join(rows) + '\n')
    open(os.path.join(d, 'tools', 'returned-no-return-debt.txt'), 'w', encoding='utf-8').write('')
    # the row has no dispatched_at, so its key lives in the dispatched-at debt file - putting it in the other one is
    # the fixture's mistake, not the writer's
    open(os.path.join(d, 'tools', 'dispatched-at-debt.txt'), 'w', encoding='utf-8').write('row-a\t%s\n' % old_digest_for_a)
    return d


def build_sibling(root):
    """One card, two rows, two keys - both already in the debt file. The sibling case in one fixture."""
    d = os.path.join(root, 'sibling')
    os.makedirs(os.path.join(d, 'docs'), exist_ok=True)
    os.makedirs(os.path.join(d, 'tools'), exist_ok=True)
    rows = [
        '\t'.join(['row-s', 'cut', '', 'c' * 40, 'docs/cards/s-one.md', '', '']),
        '\t'.join(['row-s', 'cut', '', 'd' * 40, 'docs/cards/s-two.md', '', '']),
    ]
    open(os.path.join(d, 'docs', 'DISPATCH.tsv'), 'w', encoding='utf-8').write(
        '\t'.join(HDR) + '\n' + '\n'.join(rows) + '\n')
    open(os.path.join(d, 'tools', 'returned-no-return-debt.txt'), 'w', encoding='utf-8').write('')
    open(os.path.join(d, 'tools', 'dispatched-at-debt.txt'), 'w', encoding='utf-8').write(
        'row-s\t%s\nrow-s\t%s\n' % (dg('c' * 40 + '|docs/cards/s-one.md'), dg('d' * 40 + '|docs/cards/s-two.md')))
    return d


def rewrite_sibling_row(d):
    """The approved cell rewrite: row-s's SECOND row moves to a new card_file, so its digest moves and its sibling's
    does not. This is the shape that lost the sibling."""
    path = os.path.join(d, 'docs', 'DISPATCH.tsv')
    text = open(path, encoding='utf-8').read()
    open(path, 'w', encoding='utf-8').write(text.replace('docs/cards/s-two.md', 'docs/cards/s-two-renamed.md'))


def debt_rows(d, rel):
    path = os.path.join(d, rel)
    if not os.path.exists(path):
        return 0
    return len([ln for ln in open(path, encoding='utf-8').read().split('\n') if ln.strip() and not ln.startswith('#')])


def run(d, *args):
    r = subprocess.run([sys.executable, GATE, '--dispatch', os.path.join(d, 'docs', 'DISPATCH.tsv')] + list(args),
                       capture_output=True, text=True, cwd=d)
    return r.returncode, r.stdout


def main():
    tmp = tempfile.mkdtemp(prefix='debtwriter-')
    try:
        # row-a's cell was rewritten: the debt carries the OLD digest, the row now hashes differently.
        old = dg('an older packet_commit|an older card_file')
        d = build(tmp, old)

        rc, out = run(d)
        arm('before the writer, a moved key reads as a new fault', rc == 1 and 'RETURNED_NO_RETURN_RED' in out,
            'rc=%d %s' % (rc, out[-200:]))

        rc, out = run(d, '--write-debt')
        # the re-key and the refusal happen in the same run: the key for the moved row IS written, and the run still
        # refuses because of the card it will not invent. Both facts in one output.
        arm('the writer re-keys the approved row', 'DEBT_WRITE_KEY' in out and 'row-a' in out,
            'rc=%d %s' % (rc, out[-300:]))
        arm('the writer refuses the card it has never carried', 'DEBT_WRITE_REFUSED' in out and 'row-b' in out
            and rc == 1, 'rc=%d %s' % (rc, out[-300:]))

        # the new card is still a fault: the writer did not buy it silence
        rc, out = run(d)
        arm('the genuinely new return is still red after the writer ran', rc == 1 and 'RETURNED_NO_RETURN_RED' in out,
            'rc=%d %s' % (rc, out[-200:]))
        # and the moved key is gone from the red, which is what the writer was for
        rc2, out2 = run(d)
        arm('the moved key itself is no longer counted', 'row-a' not in out2.split('RETURNED_NO_RETURN_RED')[0][-400:],
            out2[-200:])

        # A CARD WITH TWO KEYS (main, 2027-01-01). The writer used to drop every line whose CARD was re-keyed, so a
        # card carrying two keys lost its sibling and the next run reported the sibling as a NEW fault - a fault the
        # writer created. This fixture is that case, and it stays here so the defect cannot come back quietly.
        d2 = build_sibling(tmp)
        rc, out = run(d2)
        arm('a card with two keys is green before anything moves', rc == 0 and 'RETURNED_NO_RETURN_OK' in out,
            'rc=%d %s' % (rc, out[-200:]))
        rewrite_sibling_row(d2)
        rc, out = run(d2)
        arm('the re-keyed sibling reads as a moved key, not two faults', rc == 1 and 'new=1' in out,
            'rc=%d %s' % (rc, out[-200:]))
        rc, out = run(d2, '--write-debt')
        kept = debt_rows(d2, 'tools/dispatched-at-debt.txt')
        arm('the writer keeps the sibling line and adds the new key', kept == 2, 'lines=%d %s' % (kept, out[-300:]))
        # the counter must equal what the file holds, not what the run read out of it: with the old writer the
        # file held 1 line and total_after still printed 2, and an arm that asserts the literal 2 passes both.
        arm('total_after equals the lines the file now holds', ('total_after=%d' % kept) in out,
            'lines=%d %s' % (kept, out[-300:]))
        rc, out = run(d2)
        arm('the next run is green: the sibling did not become a new fault',
            rc == 0 and 'RETURNED_NO_RETURN_OK' in out, 'rc=%d %s' % (rc, out[-200:]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print('checks=%d fails=%d' % (CHECKS[0], fails))
    print('DEBT_WRITER_TESTS_OK' if fails == 0 else 'DEBT_WRITER_TESTS_RED fails=%d' % fails)
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
