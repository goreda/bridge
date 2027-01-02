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
  cut-unrecorded     the status says `unrecorded` (an empty cell reads the same, for rows that predate the word)
                     and the row names no cut commit: nothing records where the card was cut.
  placed-unaccepted  the status says `unrecorded` and the row names a cut commit (packet_commit) that nothing
                     accepted - rule 23's "placed and not accepted".

                     Both classes used to be decided by the tree: a packet directory exists and a returns/<card>
                     directory does not. That is not a ledger fact, and on 2026-12-25 it moved a row for a reason
                     that was not work: commit 071748820 deleted returns directories to keep product source off the
                     public bridge, 1ns-9 lost its directory, and the row went from placed-unaccepted to
                     cut-unrecorded with no row changed. The split now reads the row only - status and
                     packet_commit - so deleting a returns directory cannot move a class.
  returned-verified | returned-unverified | returned-unmeasured
                     status=returned split by the `landing_verified` cell: yes / no / empty. Their sum must equal the
                     number of `returned` rows, and the run prints that check so a leak shows.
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

TERMINAL = ('returned', 'closed', 'landed', 'superseded', 'retired', 'declined', 'not-a-card-directory', 'withdrawn',
            'invalid-packet', 'unresolved-historical')
# 2027-01-02: the card's behaviour is already in the delivery tree, so nothing is owed and nothing is
# dispatched - a terminal row that no queue should carry.
TERMINAL = TERMINAL + ('already-present-in-delivery-tree',)
PACKET = re.compile(r'packets/[A-Za-z0-9._/-]+')
SHA = re.compile(r'^[0-9a-f]{7,40}$')


def cells(line):
    return line.rstrip('\n').split('\t')



def need(header, name, ledger):
    """The column's index, by name. A missing header stops the run instead of falling back to a position."""
    if name in header:
        return header.index(name)
    print('DISPATCH_STATUS_NOT_RUN %s has no %r column; the run reads columns by name and will not guess a '
          'position' % (ledger, name))
    raise SystemExit(2)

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


def classify(r, idx, pdirs, rdirs, rnv):
    status = get(r, idx['status']).strip()
    if status.startswith('returned-not-verified') or (not status and get(r, idx['card']).strip() in rnv):
        return 'returned-not-verified'
    if status.split()[:1] == ['returned']:
        lv = (get(r, idx['landing_verified']).strip().lower() if 'landing_verified' in idx else '')
        if lv == 'yes':
            return 'returned-verified'
        if lv == 'no':
            return 'returned-unverified'
        return 'returned-unmeasured'
    # The bucket looks at the WORD, not at an empty cell. On 2026-12-25 the 608 blank cells became `unrecorded`,
    # and a check that only recognised emptiness went blind: cut-unrecorded 198 -> 0 and placed-unaccepted 410 -> 0
    # while not one row changed (main, 2026-12-25 08:25). An empty cell still reads as unrecorded, for old rows.
    if not status or status.startswith('unrecorded'):
        # The row, not the tree (main, 2026-12-25 11:30). See the class notes at the top of this file: a privacy
        # purge deleted returns directories and moved a workflow class with it.
        if get(r, idx['packet_commit']).strip():
            return 'placed-unaccepted'
        return 'cut-unrecorded'
    if status.lower().startswith(TERMINAL):
        return 'other'
    path = packet(r)
    pin = get(r, idx['packet_commit']).strip()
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
    ap.add_argument('--acceptance', action='store_true',
                    help='count acceptance from the acceptance column only; the directory is not a record')
    a = ap.parse_args()
    if not os.path.exists(a.dispatch):
        print('DISPATCH_STATUS_NOT_RUN no table at ' + a.dispatch)
        return 2
    lines = [cells(l) for l in open(a.dispatch, encoding='utf-8')]
    header = lines[0] if lines else []
    rows = lines[1:]
    idx = {'card': need(header, 'card', a.dispatch),
           'status': need(header, 'status', a.dispatch),
           'packet_commit': need(header, 'packet_commit', a.dispatch)}
    if 'landing_verified' in header:
        idx['landing_verified'] = header.index('landing_verified')
    counts = {'bound': 0, 'unbound-pin': 0, 'unbound-path': 0, 'returned-not-verified': 0,
              'returned-verified': 0, 'returned-unverified': 0, 'returned-unmeasured': 0,
              'cut-unrecorded': 0, 'placed-unaccepted': 0, 'other': 0}
    if a.acceptance:
        # The weekly count reads one column and nothing else (main, 2026-12-25 11:34). Acceptance is a written record;
        # a directory is not one, and the privacy purge of 071748820 emptied 250 returns directories, so any count that
        # reads them falls for a reason that has nothing to do with work.
        i = need(header, 'acceptance', a.dispatch)
        # The vocabulary is one file, read here and rendered into the doc by tools/gen-acceptance-doc.py, so a value
        # added to the list is counted without touching this tool and a value written into the table that the list
        # does not name is an error (main, 2026-12-25 12:37).
        import csv as _csv
        vpath = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                             'docs', 'bridge', 'ACCEPTANCE-VALUES.tsv')
        if not os.path.exists(vpath):
            print('ACCEPTANCE_VALUES_MISSING no vocabulary at docs/bridge/ACCEPTANCE-VALUES.tsv')
            return 2
        # A value the vocabulary marks HISTORICAL is no longer written, so it is printed with that label instead of
        # beside a live counter: `accepted=0` read as "nobody accepted anything" while the two states that replaced it
        # sat on the same line (main, 2026-12-27 20:33).
        vocab = list(_csv.DictReader(open(vpath, encoding='utf-8'), delimiter='\t'))
        words = [r['value'].strip() for r in vocab if (r.get('value') or '').strip()]
        historical = {r['value'].strip() for r in vocab
                      if 'HISTORICAL' in ' '.join(str(v) for v in r.values()).upper()}
        if not words:
            print('ACCEPTANCE_VALUES_EMPTY docs/bridge/ACCEPTANCE-VALUES.tsv names no value')
            return 2
        tally = {w: 0 for w in words}
        bad = 0
        for r in rows:
            v = (r[i].strip() if len(r) > i else '')
            if v in tally:
                tally[v] += 1
            elif ':' in v and v.split(':', 1)[0].strip() in tally:
                # 2026-12-29: a cell that carries the value and then the sentence that explains it - `declined: the
                # claimed behaviour is absent on the pinned base` - was counted as a word nobody knew, so a correct
                # row produced an UNRECOGNISED red. The vocabulary must carry the words the queue uses; the sentence
                # after the value is the row's reason, not a second word.
                tally[v.split(':', 1)[0].strip()] += 1
            else:
                bad += 1
                print('ACCEPTANCE_UNRECOGNISED %s %r (one of %s)'
                      % (r[idx['card']] if len(r) > idx['card'] else '?', v[:40], ' / '.join(words)))
        def render(w):
            return '%s=%d%s' % (w, tally[w], ' (historical)' if w in historical else '')
        print('ACCEPTANCE rows=%d %s unrecognised=%d'
              % (len(rows), ' '.join(render(w) for w in words), bad))
        print('ACCEPTANCE_RED unrecognised=%d' % bad if bad else 'ACCEPTANCE_OK unrecognised=0 rows=%d' % len(rows))
        return 0 if bad == 0 else 1
    pdirs, rdirs, rnv = packet_dirs(), return_dirs(), rnv_cards()
    detail = {k: [] for k in counts}
    for r in rows:
        c = classify(r, idx, pdirs, rdirs, rnv)
        counts[c] += 1
        detail[c].append((get(r, idx['card']), get(r, idx['packet_commit']).strip()[:9], packet(r) or '-',
                          get(r, idx['status']).strip()[:60]))
    if a.rows:
        for d in detail.get(a.rows, []):
            print('\t'.join(d))
    print('DISPATCH_STATUS rows=%d bound=%d unbound-pin=%d unbound-path=%d returned-not-verified=%d '
          'returned-verified=%d returned-unverified=%d returned-unmeasured=%d '
          'cut-unrecorded=%d placed-unaccepted=%d other=%d'
          % (len(rows), counts['bound'], counts['unbound-pin'], counts['unbound-path'],
             counts['returned-not-verified'], counts['returned-verified'], counts['returned-unverified'],
             counts['returned-unmeasured'], counts['cut-unrecorded'], counts['placed-unaccepted'],
             counts['other']))
    returned_rows = sum(1 for r in rows if get(r, idx['status']).strip().split()[:1] == ['returned'])
    split = counts['returned-verified'] + counts['returned-unverified'] + counts['returned-unmeasured']
    print('DISPATCH_RETURNED_SPLIT returned_rows=%d verified=%d unverified=%d unmeasured=%d %s'
          % (returned_rows, counts['returned-verified'], counts['returned-unverified'],
             counts['returned-unmeasured'],
             'OK' if split == returned_rows else 'LEAK %+d' % (returned_rows - split)))
    if a.json:
        print(json.dumps({'rows': len(rows), **counts}))
    return 0


if __name__ == '__main__':
    sys.exit(main())
