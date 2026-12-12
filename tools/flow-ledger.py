#!/usr/bin/env python3
"""Generate docs/review/FLOW.tsv from the bridge itself.

Columns, and where each one comes from - none of them is typed by hand:
  id              a card: every packets/*/TASK.md, plus every row in QUEUE-IN2TINCT.md or
                  QUEUE-1NS.md. The two are different facts and are never added or substituted:
                  `cards cut` counts the packets, `queued` counts the rows. Measured 2026-12-12:
                  cut=566, queued=69 - so a queue row is a dispatch record, not the card's existence.
  queued          yes when the card has a row in a queue file, no when it exists only as a packet
  dispatched      three states, never two: the date from docs/DISPATCH.tsv (derived from the packet
                  commit); `lab unknown (pre-series)` when the card id predates the 1ns/in2 series, so
                  no lab was ever recorded - a period in which the event was not recorded, not an
                  unmeasured event; `not dispatched` for a series card with no dispatch row
  lab             which queue file the card is in (in2 / 1ns)
  cut             the date in the row's own cut text
  sent            a packet directory exists for the card (packets/*/<id>/TASK.md)
  returned        returns/<id>/ exists AND tools/check-return-evidence.py exits 0
  second-read     not measured - the bridge holds no second-read record
  merged          derived from docs/review/CARD-LANDINGS.tsv: a landing commit whose subject names
                  the card id. Not typed, not remembered (2446a). `not measured` only when no
                  landing commit names the card within the scanned window
  in_owner_build  unknown (CI cannot read the owner's home) - .gor-install-state.tsv lives in the
                  owner's own macOS home and the gorci runner cannot read it. Measured, not assumed:
                  run 48970632488 printed `no .gor-install-state.tsv found under /Users/gorci`. The
                  only source is the owner's own --update receipt

A column that cannot be measured is written as `not measured` or `source missing`, never
guessed. Run from the repository root: python3 tools/flow-ledger.py

WORKERS view (python3 tools/flow-ledger.py --workers): per lab, the cards still open and
how many of them carry a return the checker accepts. It is NOT a count of busy workers:
a lab's seat occupancy is published nowhere this repository can read, so "17 of 20 workers
busy" cannot be measured here and is not written.
"""
import os, re, subprocess, sys

LANDED = {}
QUEUES = [('in2', 'QUEUE-IN2TINCT.md'), ('1ns', 'QUEUE-1NS.md')]
ROW = re.compile(r'^\|\s*`?((?:in2|1ns)-\d+|gorav-kit-\d+)`?\s*\|')

def packet_dates():
    """packet dir -> the date in its name (dia-YYYYMMDD-...), no git call per card."""
    out = {}
    for root, _, files in os.walk('packets'):
        if 'TASK.md' in files:
            d = os.path.basename(root)
            parent = os.path.basename(os.path.dirname(root))
            m = re.search(r'(\d{4})(\d{2})(\d{2})', parent)
            if m:
                out[d] = '%s-%s-%s' % m.groups()
    return out


def packets():
    out = set()
    for root, _, files in os.walk('packets'):
        for f in files:
            if f == 'TASK.md':
                out.add(os.path.basename(root))
    return out

EVIDENCE_KEYS = re.compile(r'^\s*(toolchain|result|file):')

def landings():
    """card id -> first landing commit seen, from docs/review/CARD-LANDINGS.tsv."""
    out = {}
    path = 'docs/review/CARD-LANDINGS.tsv'
    if not os.path.exists(path):
        return out
    for line in open(path, encoding='utf-8'):
        if line.startswith('#') or line.startswith('card\t'):
            continue
        parts = line.rstrip('\n').split('\t')
        if len(parts) >= 4 and parts[0] not in out:
            out[parts[0]] = '%s %s %s' % (parts[1], parts[2], parts[3])
    return out


SERIES = re.compile(r'^(?:in2|1ns)-\d+$|^gorav-kit-\d+$')


def dispatches():
    out = {}
    path = 'docs/DISPATCH.tsv'
    if not os.path.exists(path):
        return out
    for line in open(path, encoding='utf-8'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) >= 3 and parts[0] != 'card':
            out.setdefault(parts[0], parts[2])
    return out


def returned(cid):
    """Returned states, and what separates them:
       no        - returns/<id>/ does not exist
       template  - the desk made a directory, wrote EVIDENCE.md, and the lab sent no bytes at all.
                   An empty template is not a return; it is the desk's own form.
       desk-evidence - the directory says in its own DESK-NOTE.txt that it is the desk's measurement
                   and not a lab return (1ns-310). It is evidence, not a return, and it is not
                   counted as one.
       lab-fail  - the lab's bytes are there but the checker refuses the evidence format
                   (e.g. 1ns-186 carries main.swift, Package.diff and SHA256SUMS and still fails
                   on a missing `toolchain:` line). The bytes stand; the form does not.
       yes       - the checker exits 0.
    """
    d = os.path.join('returns', cid)
    if not os.path.isdir(d):
        return 'no'
    note = os.path.join(d, 'DESK-NOTE.txt')
    if os.path.exists(note):
        try:
            if 'NOT a lab return' in open(note, encoding='utf-8', errors='replace').read():
                return 'desk-evidence'
        except Exception:
            pass
    payload = [f for f in os.listdir(d) if f != 'EVIDENCE.md']
    ev = os.path.join(d, 'EVIDENCE.md')
    if not os.path.exists(ev):
        return 'lab-fail' if payload else 'no'
    try:
        txt = open(ev, encoding='utf-8', errors='replace').read()
    except Exception:
        txt = ''
    has_keys = any(EVIDENCE_KEYS.match(line) for line in txt.splitlines())
    if not has_keys and not payload:
        return 'template'
    try:
        r = subprocess.run([sys.executable, 'tools/check-return-evidence.py', d],
                           capture_output=True, timeout=60)
        return 'yes' if r.returncode == 0 else 'lab-fail'
    except Exception:
        return 'checker unavailable'

def seats_reported(lab):
    """The lab's own `seats_busy_reported=N/20` line, latest one.
    A lab report, labelled as one; never measured here."""
    best = None
    for path in ('INBOX-%s.md' % ('IN2TINCT' if lab == 'in2' else '1NS'),):
        if not os.path.exists(path):
            continue
        for line in open(path, encoding='utf-8', errors='replace'):
            m = re.search(r'seats_busy_reported=(\d+)\s*/\s*20', line)
            if m:
                best = m.group(1)
    return '%s/20 (lab report)' % best if best else 'not reported'

def workers(rows):
    """Two sets, never one in place of the other. `queued` counts queue rows (a dispatch record);
    `cards` counts packets (the card's existence). Dispatch itself is still unknown: `pulled_at`
    in docs/CROUPIER.tsv is one bulk pull, so it cannot separate "handed to a lab" from "swept in"."""
    print('lab\tqueued open\tcards open\taccepted returns\tseats_busy_reported')
    for lab in ('in2', '1ns'):
        mine = [r for r in rows if r[1] == lab]
        q = [r for r in mine if r[8] == 'yes']
        p = [r for r in mine if r[3] == 'yes']
        ok = [r for r in mine if r[4] == 'yes']
        print('%s\t%d\t%d\t%d\t%s' % (lab, len(q), len(p), len(ok), seats_reported(lab)))
    print('# queued open = open cards that have a row in a queue file (a dispatch record).')
    print('# cards open = open cards that have a packet (the card exists).')
    print('# dispatch and the 20-seat cap need a per-card dispatch event; neither set supplies it.')
    print("# seats_busy_reported is the lab's own line, labelled; never measured here.")


def main():
    have_packet = packets()
    pdate = packet_dates()
    global LANDED
    LANDED = landings()
    disp = dispatches()
    queued = {}
    for lab, path in QUEUES:
        if not os.path.exists(path):
            continue
        for line in open(path, encoding='utf-8'):
            m = ROW.match(line)
            if not m:
                continue
            cid = m.group(1)
            if cid in queued:
                continue
            cut = re.search(r'cut (\d{4}-\d{2}-\d{2})', line)
            queued[cid] = (lab, cut.group(1) if cut else '')
    rows = []
    # the card set is the packets plus the queue rows: a packet is the card's existence, a queue
    # row is a dispatch record. Neither replaces the other and they are never added together.
    for cid in sorted(set(have_packet) | set(queued)):
        if not re.match(r'^(?:in2|1ns)-\d+$|^gorav-kit-\d+$', cid):
            continue
        if cid in queued:
            lab, cut = queued[cid]
        elif SERIES.match(cid):
            lab, cut = ('1ns' if cid.startswith('1ns') else 'in2', '')
        else:
            lab, cut = ('unknown (pre-series)', '')
        rows.append([
            cid, lab,
            cut or pdate.get(cid, 'source missing'),
            'yes' if cid in have_packet else 'no',
            returned(cid),
            'not measured',
            LANDED.get(cid, 'not measured'),
            "unknown (CI cannot read the owner's home)",
            'yes' if cid in queued else 'no',
            disp.get(cid) or ('lab unknown (pre-series)' if not SERIES.match(cid) else 'not dispatched'),
        ])
    def _key(r):
        # gorav-kit-<n> is a card id too; its numeric part is the last segment
        num = r[0].rsplit('-', 1)[-1]
        return (r[1], int(num) if num.isdigit() else 0, r[0])
    rows.sort(key=_key)
    if '--workers' in sys.argv:
        workers(rows)
        return
    with open('docs/review/FLOW.tsv', 'w', encoding='utf-8') as f:
        f.write('# cards cut=%d queued=%d  accepted returns (returns/ path only)=%d\n'
                % (len(have_packet), len(queued), sum(1 for r in rows if r[4] == 'yes')))
        f.write('id\tlab\tcut\tsent\treturned\tsecond-read\tmerged\tin_owner_build\tqueued\tdispatched\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')
    print('rows:', len(rows))

if __name__ == '__main__':
    main()
