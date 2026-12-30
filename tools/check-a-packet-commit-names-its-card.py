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


def message(sha):
    r = subprocess.run(['git', 'log', '-1', '--format=%B', sha], cwd=ROOT, capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else ''


def rows():
    with open(ROOT / 'docs' / 'DISPATCH.tsv', encoding='utf-8') as fh:
        return list(csv.DictReader(fh, delimiter='\t'))


def main():
    checked = named = none = red = 0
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
        if card and card in message(cell):
            named += 1
        else:
            red += 1
            print('PACKET_CELL_NAMES_ANOTHER_JOB card=%s commit=%s - the message does not name the card' % (card, cell[:9]))
    print('PACKET_NAMES_CARD checked=%d named=%d packet_none=%d red=%d debt_as_of=2026-12-30 - the red count is a standing debt measured today, not a verdict on this push' % (checked, named, none, red))
    if '--debt' in sys.argv:
        return 0
    return 1 if red else 0


if __name__ == '__main__':
    sys.exit(main())
