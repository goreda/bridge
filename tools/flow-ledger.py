#!/usr/bin/env python3
"""Generate docs/review/FLOW.tsv from the bridge itself.

Columns, and where each one comes from - none of them is typed by hand:
  id              a card id in QUEUE-IN2TINCT.md or QUEUE-1NS.md
  lab             which queue file the card is in (in2 / 1ns)
  cut             the date in the row's own cut text
  sent            a packet directory exists for the card (packets/*/<id>/TASK.md)
  returned        returns/<id>/ exists AND tools/check-return-evidence.py exits 0
  second-read     not measured - the bridge holds no second-read record
  merged          not measured - the bridge cannot see the product tree
  in_owner_build  source missing - .gor-install-state.tsv is produced on the Mac and is
                  not in any repository, so this column stays empty until runner-grep.yml
                  prints the installed sha

A column that cannot be measured is written as `not measured` or `source missing`, never
guessed. Run from the repository root: python3 tools/flow-ledger.py

WORKERS view (python3 tools/flow-ledger.py --workers): per lab, the cards still open and
how many of them carry a return the checker accepts. It is NOT a count of busy workers:
a lab's seat occupancy is published nowhere this repository can read, so "17 of 20 workers
busy" cannot be measured here and is not written.
"""
import os, re, subprocess, sys

QUEUES = [('in2', 'QUEUE-IN2TINCT.md'), ('1ns', 'QUEUE-1NS.md')]
ROW = re.compile(r'^\|\s*`?((?:in2|1ns)-\d+)`?\s*\|')

def packets():
    out = set()
    for root, _, files in os.walk('packets'):
        for f in files:
            if f == 'TASK.md':
                out.add(os.path.basename(root))
    return out

EVIDENCE_KEYS = re.compile(r'^\s*(toolchain|result|file):')

def returned(cid):
    """Returned states, and what separates them:
       no        - returns/<id>/ does not exist
       template  - the desk made a directory, wrote EVIDENCE.md, and the lab sent no bytes at all.
                   An empty template is not a return; it is the desk's own form.
       lab-fail  - the lab's bytes are there but the checker refuses the evidence format
                   (e.g. 1ns-186 carries main.swift, Package.diff and SHA256SUMS and still fails
                   on a missing `toolchain:` line). The bytes stand; the form does not.
       yes       - the checker exits 0.
    """
    d = os.path.join('returns', cid)
    if not os.path.isdir(d):
        return 'no'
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

CAP = 20  # dispatch cap = seat count per lab (2447 B2c)

def seats_reported(lab):
    """The lab's own `seats_busy_reported=N/20` line, latest one, with its date.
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
    print('lab\topen_dispatched\topen_queue\taccepted returns\tseats_busy_reported')
    for lab in ('in2', '1ns'):
        mine = [r for r in rows if r[1] == lab]
        open_cards = [r for r in mine if r[4] != 'yes']
        ok = [r for r in mine if r[4] == 'yes']
        sent = [r for r in open_cards if r[3] == 'yes']
        unsent = [r for r in open_cards if r[3] != 'yes']
        over = max(0, len(sent) - CAP)
        # over the cap, the newest cuts are queue, not dispatch
        queue = unsent + (sent[-over:] if over else [])
        dispatched = sent[:len(sent) - over] if over else sent
        print('%s\t%d\t%d\t%d\t%s' % (lab, len(dispatched), len(queue), len(ok), seats_reported(lab)))
        print('   dispatched: %s' % (', '.join(r[0] for r in dispatched) or '-'))
        print('   queue:      %s' % (', '.join(r[0] for r in queue) or '-'))
    print('# open_dispatched is measured (a packet exists and the card is open).')
    print('# the cap is %d per lab: anything past it is queue, listed by newest cut first.' % CAP)
    print("# seats_busy_reported is the lab's own line, labelled; it is never measured here.")

def ceiling(rows):
    """docs/review/DISPATCH-CEILING.tsv - the dispatch cap answered without touching a
    FLOW column (2446: no column changes). One row per lab.
    open_dispatched is measured: the card is open and a packet exists for it.
    Past CAP the newest cuts are queue, not dispatch, and they are named here."""
    out = ['lab\topen_dispatched\topen_queue\tcap\tseats_busy_reported\tdispatched_ids\tqueue_ids']
    for lab in ('in2', '1ns'):
        mine = [r for r in rows if r[1] == lab]
        open_cards = [r for r in mine if r[4] != 'yes']
        sent = [r for r in open_cards if r[3] == 'yes']
        unsent = [r for r in open_cards if r[3] != 'yes']
        over = max(0, len(sent) - CAP)
        queue = unsent + (sent[-over:] if over else [])
        dispatched = sent[:len(sent) - over] if over else sent
        out.append('\t'.join([lab, str(len(dispatched)), str(len(queue)), str(CAP),
                              seats_reported(lab),
                              ','.join(r[0] for r in dispatched) or '-',
                              ','.join(r[0] for r in queue) or '-']))
    open('docs/review/DISPATCH-CEILING.tsv', 'w', encoding='utf-8').write('\n'.join(out) + '\n')
    print('rows:', len(out) - 1)


def main():
    have_packet = packets()
    rows = []
    seen = set()
    for lab, path in QUEUES:
        if not os.path.exists(path):
            continue
        for line in open(path, encoding='utf-8'):
            m = ROW.match(line)
            if not m:
                continue
            cid = m.group(1)
            if cid in seen:
                continue
            seen.add(cid)
            cut = re.search(r'cut (\d{4}-\d{2}-\d{2})', line)
            if not cut:
                # the row carries no cut date: read it from the commit that added the card's packet
                try:
                    r = subprocess.run(['git', 'log', '-1', '--format=%ad', '--date=short',
                                        '--', 'packets/*/%s/TASK.md' % cid],
                                       capture_output=True, text=True, timeout=30)
                    got = r.stdout.strip()
                except Exception:
                    got = ''
            rows.append([
                cid, lab,
                cut.group(1) if cut else (got or 'source missing'),
                'yes' if cid in have_packet else 'no',
                returned(cid),
                'not measured',
                'not measured',
                'source missing',
            ])
    rows.sort(key=lambda r: (r[1], int(r[0].split('-')[1])))
    if '--workers' in sys.argv:
        workers(rows)
        return
    if '--ceiling' in sys.argv:
        ceiling(rows)
        return
    with open('docs/review/FLOW.tsv', 'w', encoding='utf-8') as f:
        f.write('id\tlab\tcut\tsent\treturned\tsecond-read\tmerged\tin_owner_build\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')
    print('rows:', len(rows))

if __name__ == '__main__':
    main()
