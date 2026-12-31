#!/usr/bin/env python3
"""A `cut` row in the queue must have a packet, and the ledger must say cut too.

Two facts have to hold for every row QUEUE-1NS.md stamps `cut`, and each one has its own
way of being wrong:

  1. the card has a packet in the tree - asked by CARD NAME (packets/*/<card>), never by
     turning the row's timestamp into a directory name. That derivation was a real mistake
     made by hand on 2026-12-30: two rows were called 'packet missing' when the packet
     existed and only the stamp pointed at the wrong minute.
  2. the card's status cell in docs/DISPATCH.tsv starts with `cut`. The queue file is
     hand-written and nothing regenerates it, so it drifts from the ledger silently; on
     2026-12-30 seven of ten cut rows disagreed with the ledger.

The third word, `cut_private` (main, 2026-12-31). A card cut in the product tree that travels as a card file in
goreda/instinct - `docs/cards/gorav/CARD-G-063.md` - has no packet here BY DESIGN, so `cut` would be false about it
and a word nobody judges would be an invisibility cloak. `cut_private` is judged, not waved through: the row's
EVIDENCE cell must name a card in goreda/instinct (a docs/cards/....md path), and the card must NOT have a packet -
if it has one, the word is not true and the row is refused. It gets its own counter and its own name on the verdict
line, never folded into cut_rows.

Scope. The two conditions are enforced on rows a push TOUCHES, not on the whole file: the
rows already in the tree are standing debt, and a new gate that reddens on day one teaches
the desk to bypass it. The standing count is printed on every run with its scope, so it can
only fall, the same shape check-pins-carriage.py uses.

Exit codes: 0 nothing to fix among the rows this run judged, 1 a touched row fails, 2 the
gate could not read its inputs.
"""
from __future__ import annotations

import argparse
import csv
import glob
import os
import re
import subprocess
import sys

QUEUE = 'QUEUE-1NS.md'
DISPATCH = 'docs/DISPATCH.tsv'


def queue_rows(path):
    rows = []
    for n, line in enumerate(open(path, encoding='utf-8').read().split('\n'), 1):
        if not line.startswith('|'):
            continue
        cells = line.split('|')
        if len(cells) < 4:
            continue
        card, status = cells[1].strip(), cells[2].strip().strip('`')
        evidence = cells[3].strip() if len(cells) > 3 else ''
        if card and status:
            rows.append({'line': n, 'card': card, 'status': status, 'evidence': evidence})
    return rows


def dispatch_status(path):
    out = {}
    with open(path, encoding='utf-8') as f:
        r = csv.reader(f, delimiter='\t')
        hdr = next(r)
        ci, si = hdr.index('card'), hdr.index('status')
        for row in r:
            if len(row) > si:
                out.setdefault(row[ci], []).append(row[si].strip())
    return out


def has_packet(card):
    return bool(glob.glob(os.path.join('packets', '*', card)))


PRIVATE_CARD = re.compile(r'docs/cards/[A-Za-z0-9_./-]+\.md')
PRIVATE_REPO = 'goreda/instinct'


def names_private_card(row):
    """A `cut_private` row has to PROVE the class it claims: the evidence cell names a card file in
    goreda/instinct. An assertion is not evidence - the word exists so a row can be looked at, not so it can stop
    being looked at."""
    ev = row.get('evidence') or ''
    return bool(PRIVATE_CARD.search(ev)) and PRIVATE_REPO in ev


def touched_lines(base):
    """Line numbers of QUEUE-1NS.md a diff against base adds."""
    try:
        out = subprocess.run(['git', 'diff', '-U0', base, '--', QUEUE],
                             capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return None
    if out.returncode != 0:
        return None
    added = set()
    for m in re.finditer(r'^@@ -\S+ \+(\d+)(?:,(\d+))? @@', out.stdout, re.M):
        start = int(m.group(1)); count = int(m.group(2) or 1)
        added.update(range(start, start + count))
    return added


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--against', default='origin/main')
    ap.add_argument('--changed', action='store_true',
                    help='judge only the rows this branch adds to QUEUE-1NS.md')
    a = ap.parse_args(argv)

    if not os.path.exists(QUEUE) or not os.path.exists(DISPATCH):
        print('QUEUE_AGREES_NO_INPUT %s or %s is not here' % (QUEUE, DISPATCH))
        return 2

    rows = queue_rows(QUEUE)
    disp = dispatch_status(DISPATCH)
    touched = touched_lines(a.against) if a.changed else None
    if a.changed and touched is None:
        print('QUEUE_AGREES_NO_BASE cannot diff %s against %s' % (QUEUE, a.against))
        return 2

    cut = [r for r in rows if r['status'] == 'cut']
    private = [r for r in rows if r['status'] == 'cut_private']
    standing_packet = [r for r in cut if not has_packet(r['card'])]
    standing_ledger = [r for r in cut + private if not any(s.startswith('cut') for s in disp.get(r['card'], []))]
    standing_private_unproven = [r for r in private if not names_private_card(r)]

    judged = 0
    failed = 0
    # MEMBERSHIP IS READ FROM THE ROW, NOT FROM THE WORD (main, 2026-12-31 11:53). A row that carries a card path in
    # goreda/instinct belongs to cut_private, and a row that says cut_private without such a path does not: otherwise
    # the word is a cloak with a nicer name. Both directions are judged, and the misworded one names the word it found
    # so the desk can move the row rather than guess what the gate wanted.
    misworded = [r for r in rows if r['status'] not in ('cut', 'cut_private') and names_private_card(r)]
    for r in cut + private:
        if touched is not None and r['line'] not in touched:
            continue
        judged += 1
        if r['status'] == 'cut':
            if not has_packet(r['card']):
                failed += 1
                print('QUEUE_ROW_NO_PACKET %s line=%d says cut and packets/*/%s does not exist'
                      % (r['card'], r['line'], r['card']))
        else:
            if not names_private_card(r):
                failed += 1
                print('QUEUE_ROW_PRIVATE_UNPROVEN %s line=%d says cut_private and its evidence names no card in %s '
                      '(a docs/cards/....md path is what proves the class, and an assertion is not a path)'
                      % (r['card'], r['line'], PRIVATE_REPO))
            if has_packet(r['card']):
                failed += 1
                print('QUEUE_ROW_PRIVATE_HAS_PACKET %s line=%d says cut_private and packets/*/%s exists - the word '
                      'is then not true, and the row belongs to cut' % (r['card'], r['line'], r['card']))
        if not any(s.startswith('cut') for s in disp.get(r['card'], [])):
            failed += 1
            print('QUEUE_ROW_LEDGER_DISAGREES %s line=%d says cut and %s records %s'
                  % (r['card'], r['line'], DISPATCH, disp.get(r['card']) or 'no row'))

    for r in misworded:
        if touched is not None and r['line'] not in touched:
            continue
        judged += 1
        failed += 1
        print('QUEUE_ROW_PRIVATE_MISWORDED %s line=%d says %s and its evidence names a card in %s - that row belongs to '
              'cut_private, because the class is read from the card path the row carries, not from the word'
              % (r['card'], r['line'], r['status'], PRIVATE_REPO))
    print('QUEUE_AGREES scope=%s judged=%d failed=%d cut_rows=%d cut_private_rows=%d standing_no_packet=%d '
          'standing_ledger_disagrees=%d standing_private_unproven=%d'
          % ('changed' if a.changed else 'tree', judged, failed, len(cut), len(private),
             len(standing_packet), len(standing_ledger), len(standing_private_unproven))
          + ' standing_private_misworded=%d' % len(misworded))
    for r in standing_ledger:
        print('STANDING_LEDGER_DISAGREES %s line=%d says cut, ledger %s'
              % (r['card'], r['line'], disp.get(r['card']) or 'no row'))
    # 2026-12-31 (main): the verdict word follows the exit. In tree mode the exit is 0 whatever `failed` says - the
    # behaviour this gate already had, printed here rather than changed tonight.
    _red = bool(failed) if a.changed else False
    _scope = 'changed' if a.changed else 'tree'
    if _red:
        print('QUEUE_AGREES_RED failed=%d scope=%s' % (failed, _scope))
    elif failed:
        # TREE MODE MUST NOT SAY OK OVER FINDINGS (main, 2026-12-31 11:49). Tree mode does not refuse a push - that is
        # the push path's job - but `QUEUE_AGREES_OK failed=1` is the word and the count disagreeing in the same line.
        # The line keeps the count, names the mode, and carries no pass word at all.
        print('QUEUE_AGREES_STANDING failed=%d scope=%s mode=reporting - these rows are red and tree mode does not '
              'refuse a push; the count is the finding, not a pass' % (failed, _scope))
    elif judged == 0:
        # AN EMPTY SCOPE IS NOT A PASS (main, 2026-12-31). This run judged no row: the line names the scope it looked
        # for and what it found there, and the verdict word says measured-nothing rather than clean. It keeps the same
        # shape as the other gates' NOTHING_TO_MEASURE lines so prepush counts it apart from the passes instead of
        # reading `judged=0` under an OK.
        print('QUEUE_AGREES_NOTHING_TO_MEASURE scope=%s judged=0 cut_rows=%d cut_private_rows=%d '
              'standing_no_packet=%d standing_ledger_disagrees=%d - no cut or cut_private row in this scope, so no '
              'row was judged; that is not a pass over the queue'
              % (_scope, len(cut), len(private), len(standing_packet), len(standing_ledger)))
    else:
        print('QUEUE_AGREES_OK failed=%d scope=%s judged=%d cut_private=%d mode=%s'
              % (failed, _scope, judged, len(private), 'refusing' if a.changed else 'reporting'))
    if a.changed:
        return 1 if failed else 0
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
