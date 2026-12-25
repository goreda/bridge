#!/usr/bin/env python3
"""One predicate for a dispatch row's binding, written once so two seats cannot measure it differently.

Four classes, and every row lands in exactly one of the first four or in `other`:

  bound              a packet path is named, the path resolves at HEAD, and the row's pin resolves that path.
  unbound-pin        a packet path is named and resolves at HEAD, but the pin does not resolve that path
                     (an empty pin is unbound-pin too: a row with no pin cannot bind its cut).
  unbound-path       a packet path is named and does not resolve at HEAD, or no packet path is named at all,
                     and the row is not in a terminal state.
  returned-not-verified
                     the card's row in `QUEUE-1NS.md` (or its own status cell) says `returned-not-verified`: the lab
                     returned a read-only verdict and the executable acceptance was never run. A return that was not
                     verified is not a return, and it is not "never sent" either.
  cut-unrecorded     the status says `unrecorded` (an empty cell reads the same, for rows that predate the word),
                     a packet directory exists on disk for this card id, and no returns/<card> directory exists:
                     the card was cut and nothing records a send or a return.
  placed-unaccepted  the status says `unrecorded` and no packet directory exists for this card id - rule 23's
                     "placed and not accepted".
  other              a terminal row (returned / closed / landed / superseded / retired / not-a-card-directory /
                     withdrawn / invalid-packet / unresolved-historical) or a row this run could not classify.

The definitions are here and in `docs/bridge/DISPATCH-STATUS.md`; the two are the same text on purpose. A count that
depends on which seat ran it is not a count.

Usage: tools/dispatch-status.py [--dispatch PATH] [--json] [--rows CLASS]
"""
import argparse
import json
import os
import re
import subprocess
import sys

TERMINAL = ('returned', 'closed', 'landed', 'superseded', 'retired', 'not-a-card-directory', 'withdrawn',
            'invalid-packet', 'unresolved-historical')
PACKET = re.compile(r'packets/[A-Za-z0-9._/-]+')
SHA = re.compile(r'^[0-9a-f]{7,40}$')


def cells(line):
    return line.rstrip('\n').split('\t')


def get(r, i):
    return r[i] if i < len(r) else ''


def packet(r):
    for c in r:
        m = PACKET.search(c)
        if m:
            return m.group(0).rstrip('.,`/')
    return None


def exists(rev, path):
    return subprocess.run(['git', 'cat-file', '-e', f'{rev}:{path}'],
                          capture_output=True).returncode == 0


def packet_dirs():
    out = subprocess.run(['git', 'ls-tree', '-r', '--name-only', 'HEAD', '--', 'packets'],
                         capture_output=True, text=True).stdout
    return {p.split('/')[2] for p in out.split('\n') if p.count('/') >= 2}


def return_dirs():
    out = subprocess.run(['git', 'ls-tree', '-r', '--name-only', 'HEAD', '--', 'returns'],
                         capture_output=True, text=True).stdout
    return {p.split('/')[1] for p in out.split('\n') if p.startswith('returns/') and p.count('/') >= 2}


def rnv_cards():
    try:
        text = open('QUEUE-1NS.md', encoding='utf-8').read()
    except OSError:
        return set()
    out = set()
    for line in text.splitlines():
        if 'returned-not-verified' not in line:
            continue
        for tok in re.findall(r'`([A-Za-z0-9][\w.-]{3,})`', line):
            out.add(tok)
    return out


def classify(r, pdirs, rdirs, rnv):
    status = get(r, 5).strip()
    if status.startswith('returned-not-verified') or (not status and get(r, 0).strip() in rnv):
        return 'returned-not-verified'
    # The bucket looks at the WORD, not at an empty cell. On 2026-12-25 the 608 blank cells became `unrecorded`,
    # and a check that only recognised emptiness went blind: cut-unrecorded 198 -> 0 and placed-unaccepted 410 -> 0
    # while not one row changed (main, 2026-12-25 08:25). An empty cell still reads as unrecorded, for old rows.
    if not status or status.startswith('unrecorded'):
        card = get(r, 0).strip()
        if card in pdirs and card not in rdirs:
            return 'cut-unrecorded'
        return 'placed-unaccepted'
    if status.lower().startswith(TERMINAL):
        return 'other'
    path = packet(r)
    pin = get(r, 3).strip()
    if not path or not exists('HEAD', path):
        return 'unbound-path'
    if not SHA.match(pin) or not exists(pin, path):
        return 'unbound-pin'
    return 'bound'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--json', action='store_true')
    ap.add_argument('--rows', default=None, help='print the rows of one class')
    a = ap.parse_args()
    if not os.path.exists(a.dispatch):
        print('DISPATCH_STATUS_NOT_RUN no table at ' + a.dispatch)
        return 2
    rows = [cells(l) for l in open(a.dispatch, encoding='utf-8')][1:]
    counts = {'bound': 0, 'unbound-pin': 0, 'unbound-path': 0, 'returned-not-verified': 0,
              'cut-unrecorded': 0, 'placed-unaccepted': 0, 'other': 0}
    pdirs, rdirs, rnv = packet_dirs(), return_dirs(), rnv_cards()
    detail = {k: [] for k in counts}
    for r in rows:
        c = classify(r, pdirs, rdirs, rnv)
        counts[c] += 1
        detail[c].append((get(r, 0), get(r, 3).strip()[:9], packet(r) or '-', get(r, 5).strip()[:60]))
    if a.rows:
        for d in detail.get(a.rows, []):
            print('\t'.join(d))
    print('DISPATCH_STATUS rows=%d bound=%d unbound-pin=%d unbound-path=%d returned-not-verified=%d '
          'cut-unrecorded=%d placed-unaccepted=%d other=%d'
          % (len(rows), counts['bound'], counts['unbound-pin'], counts['unbound-path'],
             counts['returned-not-verified'], counts['cut-unrecorded'], counts['placed-unaccepted'],
             counts['other']))
    if a.json:
        print(json.dumps({'rows': len(rows), **counts}))
    return 0


if __name__ == '__main__':
    sys.exit(main())
