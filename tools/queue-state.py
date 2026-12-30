#!/usr/bin/env python3
"""What the desk queue actually holds, counted apart from what the round's other numbers count.

2026-12-26 (main): the round line printed `placed 0` beside `queue 6 rows, all cut`, and a reader took the 0 to mean
"nothing is waiting to land". It meant "no product file in HEAD sits outside a ledger row". Two different sets, one line,
no labels - and that is why nobody asked for 26 hours why six ready cards had not moved.

This prints the queue's own state, and it separates the two kinds of waiting:
  full_packet  the packet carries what a landing needs (files/ or run.sh, and usually SPEC.md)
  not_built    the packet carries a task and no build (MANIFEST.tsv + TASK.md only) - there is nothing to land yet
  awaiting_delivery  the packet declares where its landing input will come from (`delivers:` in TASK.md or SPEC.md)
                     and carries no patch - a promise, named, not a state that reads as ready (main, 2026-12-29)
A row counts as pending while its state says cut and not landed.
"""
import importlib.util
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
QUEUE = ROOT / 'QUEUE-DESK.md'


def _admission():
    """The gate's own reader of `delivers:` and of what a packet carries. One definition of the rule, loaded here the
    way the gate's own test loads it: two definitions of one rule is how a word comes to mean two things."""
    spec = importlib.util.spec_from_file_location('qa', str(pathlib.Path(__file__).resolve().parent / 'check-queue-admission.py'))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def rows():
    lines = QUEUE.read_text(encoding='utf-8').split('\n')
    head = None
    for l in lines:
        if not l.strip().startswith('|'):
            continue
        cells = [c.strip() for c in l.strip().strip('|').split('|')]
        # A header is a row whose FIRST CELL is exactly `card` and one of whose cells is exactly `state`.
        # 2026-12-30: this used to be a substring test (`'card' in l and 'state' in l`), and a data row whose
        # prose said "the return states which of the 14 hunks ..." was read as the header: the whole table
        # shifted, and the queue printed pending=0 while it held two rows. A reader that finds the thing it
        # looks for INSIDE another thing has not read the table - the same class as a tree name read as a tree.
        if cells and cells[0] == 'card' and 'state' in cells:
            head = cells
            continue
        if not l.strip().startswith('|') or head is None:
            continue
        cells = [c.strip() for c in l.strip().strip('|').split('|')]
        if len(cells) < len(head) or set(cells[0]) <= set('-: ') or cells[0] == 'card':
            continue
        yield dict(zip(head, cells))


def main():
    pending, full, stub = [], [], []
    for r in rows():
        state = r.get('state', '')
        if 'not landed' not in state:
            continue
        pending.append(r)
        d = ROOT / r.get('packet', '')
        built = d.is_dir() and ((d / 'files').is_dir() or (d / 'run.sh').exists())
        (full if built else stub).append(r)
    for r in pending:
        d = ROOT / r.get('packet', '')
        built = d.is_dir() and ((d / 'files').is_dir() or (d / 'run.sh').exists())
        land = (d / 'LANDING.txt').exists()
        print('QUEUE_ROW %-62s cut=%s class=%s landing_assertion=%s' % (
            r.get('card', '?'), r.get('cut', '?'), 'full_packet' if built else 'not_built', 'yes' if land else 'no'))
    qa = _admission()
    awaiting = []
    for r in pending:
        d = ROOT / r.get('packet', '')
        if not d.is_dir() or qa.carried_patches(str(d)):
            continue
        if qa.declared_delivery(str(d)):
            awaiting.append(r)
    for r in awaiting:
        print('QUEUE_AWAITING_DELIVERY %-50s cut=%s delivers=%s' % (
            r.get('card', '?'), r.get('cut', '?'), qa.declared_delivery(str(ROOT / r.get('packet', '')))[:70]))
    print('QUEUE_STATE pending=%d full_packet=%d not_built=%d landing_assertion=%d awaiting_delivery=%d - pending is every row whose state says '
          'cut and not landed; full_packet is a packet with files/ or run.sh, not_built is a packet with a task and no build; '
          'awaiting_delivery is a pending packet that names where its landing input will come from and carries no patch yet'
          % (len(pending), len(full), len(stub), sum(1 for r in full if (ROOT / r.get('packet', '') / 'LANDING.txt').exists()), len(awaiting)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
