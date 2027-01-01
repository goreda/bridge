#!/usr/bin/env python3
"""A row that says a card is cut or not landed must sit on a queue, or nobody is working it.

Two words are read, and their counts are printed separately: a single number cannot carry two
words, and a clean queue for one word says nothing about the other. The queue is three files -
QUEUE-DESK.md, QUEUE-1NS.md and QUEUE-IN2TINCT.md - matched on the card id in the first cell of a
table row, never on a line count.

The existing unowned cards are a baseline of ids, one per word, and they may only fall. A new
unowned card refuses, by id.
"""
import csv, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
QUEUES = ('QUEUE-DESK.md', 'QUEUE-1NS.md', 'QUEUE-IN2TINCT.md')
WORDS = ('cut', 'not-landed', 'cut_private')  # cut_private added 2026-12-31: a product-tree card cut without a bridge packet
BASE = ROOT / 'docs' / 'bridge' / 'UNOWNED-BASELINE.tsv'


def queue_ids(only=None):
    ids = set()
    for name in ((only,) if only else QUEUES):
        p = ROOT / name
        if not p.exists():
            continue
        # three queue files, three dialects: cells split on the pipe, the first cell trimmed of
        # spaces and backticks. The parser learns the shape of a table, not the shape of a file.
        for line in p.read_text(encoding='utf-8').splitlines():
            if not line.startswith('|'):
                continue
            first = line.split('|')[1].strip().strip('`').strip()
            if re.fullmatch(r'[A-Za-z0-9._-]+', first):
                ids.add(first)
    return ids


def rows_by_word():
    with open(ROOT / 'docs' / 'DISPATCH.tsv', encoding='utf-8') as fh:
        rows = list(csv.DictReader(fh, delimiter='\t'))
    return {w: [r['card'] for r in rows if r['status'] == w] for w in WORDS}


def blob_of(rel):
    return subprocess.run(['git', 'hash-object', rel], cwd=ROOT,
                          capture_output=True, text=True).stdout.strip()


def dispatch_blob():
    return blob_of('docs/DISPATCH.tsv')


def queue_blobs():
    return ['# queue_blob %s %s' % (name, blob_of(name)) for name in QUEUES]


def baseline():
    base = {w: set() for w in WORDS}
    if BASE.exists():
        for line in BASE.read_text(encoding='utf-8').splitlines():
            if line.startswith('#') or line.startswith('word\t'):
                continue
            if not line.strip():
                continue
            word, card = line.split('\t')[:2]
            base.setdefault(word, set()).add(card)
    return base


def main():
    if '--write-baseline' in sys.argv:
        q = queue_ids()
        rw = rows_by_word()
        blob = dispatch_blob()
        out = ['# dispatch_blob %s - the baseline below was measured against this blob; a later blob does not move these rows, it adds a new measurement' % blob]
        out += queue_blobs()
        out += ['# every input is pinned, because a measurement whose inputs can move is not a measurement: the dispatch was fixed and the queues were not',
                'word\tcard\treason']
        for w in WORDS:
            for card in sorted(c for c in rw[w] if c not in q):
                out.append('%s\t%s\tunowned at 2026-12-30 12:30 +03, counted across %s' % (w, card, ', '.join(QUEUES)))
        BASE.write_text('\n'.join(out) + '\n', encoding='utf-8')
        print('UNOWNED_BASELINE_WRITTEN rows=%d blob=%s file=%s' % (len(out) - 5, blob, BASE.relative_to(ROOT)))
        return 0
    q = queue_ids()
    desk = queue_ids(only='QUEUE-DESK.md')
    rw = rows_by_word()
    base = baseline()
    prepush = (ROOT / 'tools' / 'bridge-prepush.sh').read_text(encoding='utf-8')
    wired = 'check-a-cut-has-an-owner.py' in prepush
    print('UNOWNED_WIRING wired=%s - %s' % ('prepush' if wired else 'no',
          'this gate runs in every push' if wired else 'this gate is NOT in the push; it runs only when someone runs it by hand'))
    print('UNOWNED_SCOPE cut_no_desk_row=%d cut_no_queue_row_all_labs=%d not_landed_no_queue_row_all_labs=%d - three scopes, printed apart because one number cannot carry three' %
          (len([c for c in rw['cut'] if c not in desk]),
           len([c for c in rw['cut'] if c not in q]),
           len([c for c in rw['not-landed'] if c not in q])))
    red = 0
    for name in QUEUES:
        mentioned = [c for c in rw['cut'] if c in (ROOT / name).read_text(encoding='utf-8') and c not in queue_ids(only=name)]
        if mentioned:
            print('UNOWNED_PROSE file=%s cards=%s - named in the file but on no table row, so not queued' % (name, ','.join(mentioned)))
    for w in WORDS:
        unowned = [c for c in rw[w] if c not in q]
        new = [c for c in unowned if c not in base.get(w, set())]
        cleared = [c for c in base.get(w, set()) if c not in unowned]
        for c in unowned:
            print('UNOWNED card=%s word=%s%s' % (c, w, ' NEW' if c in new else ''))
        if not rw[w]:
            # 2027-01-02 (main): a word with no rows is not a measurement of zero. It printed
            # `rows=0`, and prepush's zero-scope reader took that single field as the whole gate's
            # scope, so a gate that had judged 27 rows was reported as passing over nothing. The
            # word says so in words now, and the aggregate below is what a reader counts.
            print('UNOWNED_COUNT word=%s population=none NOTHING_TO_MEASURE - no DISPATCH row carries this word today, so there is nothing here to judge' % w)
        else:
            print('UNOWNED_COUNT word=%s rows=%d unowned=%d baseline=%d new=%d cleared=%d' %
                  (w, len(rw[w]), len(unowned), len(base.get(w, set())), len(new), len(cleared)))
        red += len(new)
    total = sum(len(rw[w]) for w in WORDS)
    print('UNOWNED_POPULATION rows=%d %s - rows is the sum over the three words, and it is the only number here that says whether this gate measured anything' %
          (total, ' '.join('%s=%d' % (w, len(rw[w])) for w in WORDS)))
    if not total:
        print('UNOWNED_NOTHING_TO_MEASURE - no DISPATCH row carries any of the three words, so this gate judged nothing')
        return 3
    if red:
        print('UNOWNED_RED new=%d - a card says it is cut or not landed and sits on no queue' % red)
        return 1
    print('UNOWNED_OK words=%d new=0 dispatch_blob=%s counted_across=%s' % (len(WORDS), dispatch_blob(), '|'.join(QUEUES)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
