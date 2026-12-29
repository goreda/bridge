#!/usr/bin/env python3
"""Count the returns ledger, and refuse to print a number it could not parse.

Why this exists (2026-12-29): the desk counted RETURNS-1NS.md with a one-line awk that read the wrong cell and printed
zero. Zero is a number, so nobody looked: the file holds 117 rows and the sentence "returns: 0" sat in a report. A
selector that cannot parse has to say so - the failure mode here is not a wrong count, it is a confident zero.

The row shape is the one the file's own header states, nine cells:

    card | lab | date | verdict | lab pin | card commit today | receipt | evidence | disposition

`disposition` is the desk's word for what it did with the return, and it is the last cell. A row with any other cell
count is a parse failure, not a row to skip.

Usage: tools/return-count.py [PATH]        (default RETURNS-1NS.md)
       prints RETURNS_COUNT rows=N labs=... dispositions=N known_rows=N unknown_rows=N, then one line per known
       disposition, biggest first, then RETURNS_UNKNOWN_DISPOSITION <word> rows=N for every word outside the
       vocabulary - named, counted, and folded into no bucket. An unknown word does not reject the file: one row does
       not make 117 unreadable. Exit 0 clean, 2 when the ledger or a ROW could not be read at all - and then it prints
       NO count, because a number over a partial parse is the confident zero this tool exists to stop.
"""
import collections
import sys

CELLS = 9
# The words the ledger actually uses for what the desk did with a return (main, 2026-12-29 11:32). A word outside this
# list is printed by name with its row count and folded into NO bucket: a typo is not a second disposition, and a reader
# who has to memorise two spellings of one word cannot count. `return` sits outside on purpose - it is `returned` with a
# letter missing, and the row gets fixed at its source rather than merged here.
KNOWN_DISPOSITIONS = ('returned', 'returned-not-verified', 'returned-unlanded', 'landed-verified', 'accepted',
                      'pulled', 'read-only', 'withdrawn', 'superseded', 'hold', 'closed')
NAMES = ('card', 'lab', 'date', 'verdict', 'lab_pin', 'card_commit', 'receipt', 'evidence', 'disposition')


def cells_of(line):
    return [c.strip() for c in line.strip().strip('|').split('|')]


def main(argv):
    path = argv[1] if len(argv) > 1 else 'RETURNS-1NS.md'
    try:
        lines = open(path, encoding='utf-8').read().splitlines()
    except OSError as e:
        print('RETURNS_PARSE_REFUSED cannot read %s: %s - no count is printed' % (path, e))
        return 2
    rows, bad = [], []
    for n, line in enumerate(lines, start=1):
        if not line.startswith('|'):
            continue
        cells = cells_of(line)
        if all(set(c) <= set('-: ') for c in cells):
            continue                      # the header separator
        if cells and cells[0].lower() == 'card':
            continue                      # the header row itself
        if len(cells) != CELLS:
            bad.append((n, len(cells)))
            continue
        rows.append(dict(zip(NAMES, cells)))
    if bad:
        for n, got in bad[:5]:
            print('RETURNS_PARSE_REFUSED %s:%d has %d cells, the ledger states %d' % (path, n, got, CELLS))
        print('RETURNS_PARSE_REFUSED %d row(s) could not be read, so no count is printed: a number over a partial '
              'parse is the confident zero this tool exists to stop' % len(bad))
        return 2
    if not rows:
        print('RETURNS_PARSE_REFUSED %s holds no data row, so no count is printed' % path)
        return 2
    labs = collections.Counter(r['lab'] for r in rows)
    disp = collections.Counter(r['disposition'].split()[0].strip('`') if r['disposition'] else '(empty)' for r in rows)
    known = {w: n for w, n in disp.items() if w in KNOWN_DISPOSITIONS}
    unknown = {w: n for w, n in disp.items() if w not in KNOWN_DISPOSITIONS}
    n_unknown = sum(unknown.values())
    print('RETURNS_COUNT rows=%d labs=%s dispositions=%d known_rows=%d unknown_rows=%d source=%s'
          % (len(rows), ','.join('%s=%d' % kv for kv in sorted(labs.items())), len(disp), sum(known.values()),
             n_unknown, path))
    for word, n in sorted(known.items(), key=lambda kv: (-kv[1], kv[0])):
        print('  %-34s %d' % (word, n))
    for word, n in sorted(unknown.items(), key=lambda kv: (-kv[1], kv[0])):
        print('RETURNS_UNKNOWN_DISPOSITION %s rows=%d - not folded into any known bucket: fix the row at its source, '
              'because two spellings of one word make the count unreadable' % (word, n))
    if sum(known.values()) + n_unknown != len(rows):
        print('RETURNS_COUNT_GAP rows=%d known=%d unknown=%d do not add up, so this run cannot be read'
              % (len(rows), sum(known.values()), n_unknown))
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
