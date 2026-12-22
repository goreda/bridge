#!/usr/bin/env python3
"""Rule 186: a copied cell is the cell, whole.

usage: tools/check-cell-copies.py [packet dir ...]

Reads every `files/*-lines.tsv` in the packets named (two columns: card name, copied cell) and refuses a cell
that does not equal a source cell verbatim. Sources are the `status` column of docs/DISPATCH.tsv and every cell
of the four queue and returns tables. A cell that is a prefix of a source cell, or that ends in an ellipsis the
source does not have, is a cut copy and fails: the copy is what the reader measures the card against, so a cut
copy makes the card's own evidence unable to answer the card.

Why it exists: the 0030 card copied twelve ledger cells into files/receipt-lines.tsv and cut each at about 300
characters. All eight receipt cells lost the manifest digests their source rows carry, and the card went to the
lab that way. Nothing was red, because no gate read the copy.
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SURFACES = ['docs/DISPATCH.tsv', 'RETURNS-1NS.md', 'RETURNS-IN2TINCT.md', 'QUEUE-1NS.md', 'QUEUE-IN2TINCT.md']
CELL_FILES = 'files/*-lines.tsv'


def source_cells(root=ROOT):
    """{card name: set(cells)} over every surface, read verbatim."""
    out = {}
    for name in SURFACES:
        p = pathlib.Path(root) / name
        if not p.is_file():
            continue
        lines = p.read_text(encoding='utf-8').split('\n')
        if name.endswith('.tsv'):
            head = lines[0].split('\t')
            i = head.index('status') if 'status' in head else 6
            for line in lines[1:]:
                cells = line.split('\t')
                if len(cells) > i and cells[0].strip():
                    out.setdefault(cells[0].strip(), set()).add(cells[i])
        else:
            for line in lines:
                if not line.startswith('|'):
                    continue
                cells = [c.strip() for c in line.strip().strip('|').split('|')]
                if not cells or set(cells[0]) <= set('-: '):
                    continue
                card = cells[0].strip('`').strip()
                for c in cells[1:]:
                    out.setdefault(card, set()).add(c)
    return out


def check_file(path, sources):
    """[(line number, problem)] for one copied-cell file."""
    problems = []
    for n, line in enumerate(pathlib.Path(path).read_text(encoding='utf-8').split('\n'), 1):
        if not line.strip():
            continue
        if '\t' not in line:
            problems.append((n, 'not a two-column copy: no tab'))
            continue
        card, cell = line.split('\t', 1)
        card, cell = card.strip(), cell.rstrip('\n')
        cells = sources.get(card)
        if not cells:
            problems.append((n, 'no source row names %s' % card))
            continue
        if cell in cells:
            continue
        longest = max((c for c in cells if c.startswith(cell[:40])), key=len, default=None)
        if longest is not None:
            problems.append((n, '%s: copied cell is %d chars and the source cell is %d - the copy is cut'
                                % (card, len(cell), len(longest))))
        else:
            problems.append((n, '%s: copied cell equals no source cell' % card))
    return problems


def main(argv):
    dirs = argv[1:]
    if not dirs:
        dirs = sorted(str(p.parent.parent.relative_to(ROOT)) for p in ROOT.glob('packets/*/*/' + CELL_FILES))
    sources = source_cells()
    files = cells = fail = 0
    for d in dirs:
        for path in sorted(pathlib.Path(ROOT / d).glob(CELL_FILES)):
            files += 1
            lines = [l for l in path.read_text(encoding='utf-8').split('\n') if l.strip()]
            cells += len(lines)
            for n, problem in check_file(path, sources):
                fail += 1
                print('CELL_COPY_FAIL %s:%d %s' % (path.relative_to(ROOT), n, problem))
    if fail:
        print('CELL_COPY_RED files=%d cells=%d fail=%d' % (files, cells, fail))
        return 1
    print('CELL_COPY_OK files=%d cells=%d fail=0' % (files, cells))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
