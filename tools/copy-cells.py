#!/usr/bin/env python3
"""Copy a status cell whole.

A card that quotes a ledger row is making a claim about that row's text, so the copy has to be the row's own
bytes. The 0030 card copied twelve cells and cut each at about 300 characters; the eight receipt cells lost the
manifest digests their source rows carry (90814906, 1a645c74, 5d909290, e3084e03), so the card's own evidence
could not answer the question the card asked. A copy that is cut is not a copy (rule 186).

usage: tools/copy-cells.py --surface docs/DISPATCH.tsv --column status CARD [CARD...]
       tools/copy-cells.py --surface docs/DISPATCH.tsv --column status --line N CARD

Writes `card<TAB>cell` per line on stdout, verbatim, with no truncation. Exits 2 when a card is absent from the
surface or when a card has more than one row and no --line picks one, because a copy tool that chooses for you
is how the wrong cell ends up in a card.
"""
import argparse
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def rows(surface, column):
    path = ROOT / surface
    if not path.is_file():
        sys.exit('COPY_CELLS_NO_SURFACE %s is not a file' % surface)
    lines = path.read_text(encoding='utf-8').split('\n')
    if surface.endswith('.tsv'):
        head = lines[0].split('\t')
        if column not in head:
            sys.exit('COPY_CELLS_NO_COLUMN %s has no %s column' % (surface, column))
        i = head.index(column)
        for n, line in enumerate(lines[1:], 2):
            cells = line.split('\t')
            if len(cells) > i and cells[0].strip():
                yield n, cells[0].strip(), cells[i]
    else:
        for n, line in enumerate(lines, 1):
            if not line.startswith('|'):
                continue
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            if not cells or set(cells[0]) <= set('-: '):
                continue
            yield n, cells[0].strip('`').strip(), ' | '.join(cells[1:]).strip()


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--surface', required=True)
    ap.add_argument('--column', default='status')
    ap.add_argument('--line', type=int, help='pick the row at this line number when a card has more than one')
    ap.add_argument('cards', nargs='+')
    a = ap.parse_args(argv[1:])
    found = {}
    for n, name, cell in rows(a.surface, a.column):
        found.setdefault(name, []).append((n, cell))
    out, bad = [], 0
    for card in a.cards:
        hits = found.get(card, [])
        if not hits:
            print('COPY_CELLS_ABSENT %s is not a row of %s' % (card, a.surface), file=sys.stderr)
            bad = 1
            continue
        if len(hits) > 1 and a.line is None:
            print('COPY_CELLS_AMBIGUOUS %s is %d rows of %s (lines %s); pick one with --line'
                  % (card, len(hits), a.surface, ', '.join(str(n) for n, _ in hits)), file=sys.stderr)
            bad = 1
            continue
        pick = [h for h in hits if h[0] == a.line] if a.line is not None else hits
        if not pick:
            print('COPY_CELLS_NO_SUCH_LINE %s has no row at line %d' % (card, a.line), file=sys.stderr)
            bad = 1
            continue
        out.append('%s\t%s' % (card, pick[0][1]))
    if bad:
        return 2
    sys.stdout.write('\n'.join(out) + '\n')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
