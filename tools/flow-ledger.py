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

def returned(cid):
    d = os.path.join('returns', cid)
    if not os.path.isdir(d):
        return 'no'
    try:
        r = subprocess.run([sys.executable, 'tools/check-return-evidence.py', d],
                           capture_output=True, timeout=60)
        return 'yes' if r.returncode == 0 else 'evidence fails'
    except Exception:
        return 'checker unavailable'

def workers(rows):
    print('lab\topen cards\taccepted returns\tcard ids')
    for lab in ('in2', '1ns'):
        mine = [r for r in rows if r[1] == lab]
        open_cards = [r for r in mine if r[4] != 'yes']
        ok = [r for r in mine if r[4] == 'yes']
        print('%s\t%d\t%d\t%s' % (lab, len(open_cards), len(ok),
                                    ', '.join(r[0] for r in open_cards)))
    print('# seat occupancy per lab: not measurable from this repository')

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
    with open('docs/review/FLOW.tsv', 'w', encoding='utf-8') as f:
        f.write('id\tlab\tcut\tsent\treturned\tsecond-read\tmerged\tin_owner_build\n')
        for r in rows:
            f.write('\t'.join(r) + '\n')
    print('rows:', len(rows))

if __name__ == '__main__':
    main()
