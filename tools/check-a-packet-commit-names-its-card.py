#!/usr/bin/env python3
"""A packet_commit cell must point at a commit whose message names the card.

A filled cell draws no eye: a sha that resolves but talks about another piece of
work reads as a packet that exists. So the message is the thing measured, not the
resolution. A row that cannot name such a commit says `packet=none reason=<why>`,
and that reason is required - a bare `packet=none` is a blank cell wearing a word.
"""
import csv, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEX40 = re.compile(r'^[0-9a-f]{40}$')
# The rule was defined on 2026-12-30. Rows written before it are residue: counted, printed, never
# refused, and never rewritten - the past is not rewritten for a rule that did not exist. Rows written
# on or after the cutoff must name their card, and the residue may only fall.
CUTOFF = '2026-12-30'
RESIDUE_CEILING = 596


def message(sha):
    r = subprocess.run(['git', 'log', '-1', '--format=%B', sha], cwd=ROOT, capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else ''


def rows():
    with open(ROOT / 'docs' / 'DISPATCH.tsv', encoding='utf-8') as fh:
        return list(csv.DictReader(fh, delimiter='\t'))


def main():
    checked = named = none = red = residue = new_rows = 0
    for r in rows():
        card = r.get('card', '').strip()
        cell = (r.get('packet_commit') or '').strip()
        if not cell:
            continue
        if cell.startswith('packet=none'):
            none += 1
            reason = cell[len('packet=none'):].replace('reason=', '').strip()
            if not reason:
                red += 1
                print('PACKET_CELL_NO_REASON card=%s - a bare packet=none is the blank cell wearing a word' % card)
            continue
        if cell.startswith('pending:'):
            continue
        checked += 1
        if not HEX40.match(cell):
            red += 1
            print('PACKET_CELL_NOT_A_COMMIT card=%s value=%s' % (card, cell[:20]))
            continue
        ok = bool(card) and card in message(cell)
        if ok:
            named += 1
            continue
        written = (r.get('dispatched_at') or '')[:10]
        # Rows written on the cutoff day itself predate the hour the rule was defined, so they are
        # residue too: the cutoff is the day the rule came into being, and a row cannot obey a rule
        # that did not exist when it was written.
        if written and written <= CUTOFF:
            residue += 1
            continue
        new_rows += 1
        red += 1
        print('PACKET_CELL_NAMES_ANOTHER_JOB card=%s commit=%s written=%s - the message does not name the card, and this row was written under the rule' % (card, cell[:9], written or 'unknown'))
    if residue > RESIDUE_CEILING:
        red += 1
        print('PACKET_RESIDUE_GREW residue=%d ceiling=%d - rows written before the cutoff may only fall' % (residue, RESIDUE_CEILING))
    print('PACKET_NAMES_CARD checked=%d named=%d packet_none=%d residue=%d residue_ceiling=%d new_rows_unnamed=%d red=%d cutoff=%s' %
          (checked, named, none, residue, RESIDUE_CEILING, new_rows, red, CUTOFF))
    if '--debt' in sys.argv:
        return 0
    return 1 if red else 0


if __name__ == '__main__':
    sys.exit(main())
