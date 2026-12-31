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
        if card and status:
            rows.append({'line': n, 'card': card, 'status': status})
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
    standing_packet = [r for r in cut if not has_packet(r['card'])]
    standing_ledger = [r for r in cut if not any(s.startswith('cut') for s in disp.get(r['card'], []))]

    judged = 0
    failed = 0
    for r in cut:
        if touched is not None and r['line'] not in touched:
            continue
        judged += 1
        if not has_packet(r['card']):
            failed += 1
            print('QUEUE_ROW_NO_PACKET %s line=%d says cut and packets/*/%s does not exist'
                  % (r['card'], r['line'], r['card']))
        if not any(s.startswith('cut') for s in disp.get(r['card'], [])):
            failed += 1
            print('QUEUE_ROW_LEDGER_DISAGREES %s line=%d says cut and %s records %s'
                  % (r['card'], r['line'], DISPATCH, disp.get(r['card']) or 'no row'))

    print('QUEUE_AGREES scope=%s judged=%d failed=%d cut_rows=%d standing_no_packet=%d standing_ledger_disagrees=%d'
          % ('changed' if a.changed else 'tree', judged, failed, len(cut),
             len(standing_packet), len(standing_ledger)))
    for r in standing_ledger:
        print('STANDING_LEDGER_DISAGREES %s line=%d says cut, ledger %s'
              % (r['card'], r['line'], disp.get(r['card']) or 'no row'))
    # 2026-12-31 (main): the verdict word follows the exit. In tree mode the exit is 0 whatever `failed` says - the
    # behaviour this gate already had, printed here rather than changed tonight.
    _red = bool(failed) if a.changed else False
    _scope = 'changed' if a.changed else 'tree'
    if _red:
        print('QUEUE_AGREES_RED failed=%d scope=%s' % (failed, _scope))
    elif judged == 0:
        # AN EMPTY SCOPE IS NOT A PASS (main, 2026-12-31). This run judged no row: the line names the scope it looked
        # for and what it found there, and the verdict word says measured-nothing rather than clean. It keeps the same
        # shape as the other gates' NOTHING_TO_MEASURE lines so prepush counts it apart from the passes instead of
        # reading `judged=0` under an OK.
        print('QUEUE_AGREES_NOTHING_TO_MEASURE scope=%s judged=0 cut_rows=%d standing_no_packet=%d '
              'standing_ledger_disagrees=%d - no cut row in this scope, so no row was judged; that is not a pass '
              'over the queue' % (_scope, len(cut), len(standing_packet), len(standing_ledger)))
    else:
        print('QUEUE_AGREES_OK failed=%d scope=%s judged=%d mode=%s'
              % (failed, _scope, judged, 'refusing' if a.changed else 'reporting'))
    if a.changed:
        return 1 if failed else 0
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
