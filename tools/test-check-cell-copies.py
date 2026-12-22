#!/usr/bin/env python3
"""Two-way test for the cell-copy gate: an exact copy passes, a cut copy is refused and says how much was lost.

The damage this covers is 2026-12-23: the 0030 card copied twelve ledger cells into files/receipt-lines.tsv and
cut every receipt cell at about 300 characters, so the manifest digests the source rows carry were gone from the
copy - and the copy is what the reader measures the card against. A gate that cannot tell a copy from a cut copy
is not a gate, so this reads a fake surface and requires both answers.
"""
import importlib.util
import pathlib
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('cells', HERE / 'check-cell-copies.py')
C = importlib.util.module_from_spec(spec)
spec.loader.exec_module(C)
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, out)))
    if not ok:
        fails += 1


digest = 'b' * 64
cell = ('returned - a cell long enough to be cut by a copier that stops at three hundred characters, and it names '
        'the image it measured: packets/dia-20261219-1056/some-card PACKET_MANIFEST sha256=%s rows=8' % digest)
root = pathlib.Path(tempfile.mkdtemp())
(root / 'docs').mkdir()
(root / 'docs' / 'DISPATCH.tsv').write_text('card\tlab\tstatus\nsome-card\t1ns\t%s\n' % cell, encoding='utf-8')
sources = C.source_cells(root)
check("the surface is read", cell in sources.get('some-card', set()), sorted(sources))

exact = root / 'exact.tsv'
exact.write_text('some-card\t%s\n' % cell, encoding='utf-8')
check("an exact copy passes", C.check_file(exact, sources) == [], C.check_file(exact, sources))

cut = root / 'cut.tsv'
cut.write_text('some-card\t%s\n' % cell[:120], encoding='utf-8')
problems = C.check_file(cut, sources)
check("a cut copy is refused", len(problems) == 1, problems)
check("the refusal says the copy is cut", problems and 'the copy is cut' in problems[0][1], problems)
check("the refusal names both lengths", problems and 'is 120 chars' in problems[0][1], problems)

unknown = root / 'unknown.tsv'
unknown.write_text('no-such-card\t%s\n' % cell, encoding='utf-8')
problems = C.check_file(unknown, sources)
check("a cell with no source row is refused", len(problems) == 1 and 'no source row' in problems[0][1], problems)

notab = root / 'notab.tsv'
notab.write_text('some-card %s\n' % cell, encoding='utf-8')
check("a line that is not a two-column copy is refused", C.check_file(notab, sources) != [])

print("CELL_COPY_TEST %s fails=%d" % ("OK" if fails == 0 else "RED", fails))
sys.exit(1 if fails else 0)
