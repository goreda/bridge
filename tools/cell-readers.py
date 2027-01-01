#!/usr/bin/env python3
"""Which ledger cells does more than one gate read?

2027-01-01 (main, after the desk's G-065 miss): a cell read by two gates is a cell whose shape is
two seats' decision. The question "who else reads this cell?" should not depend on remembering to
ask it, so this prints the map once and the answer becomes a lookup.

Reads every `docs/*.tsv` ledger header and every `tools/*.py`, and reports, per column, which
scripts name that ledger AND carry the column name as a quoted literal. A column with two or more
readers is a SHARED cell: change it only with both gates run together.

Usage:
  tools/cell-readers.py                 # the shared cells, one per line
  tools/cell-readers.py --all           # every column, shared or not
  tools/cell-readers.py --tsv FILE      # write the whole map
  tools/cell-readers.py --run LEDGER COLUMN   # run every reader of one cell
  tools/cell-readers.py --selftest
"""
import glob
import io
import os
import re
import subprocess
import sys

QUOTED = re.compile(r"""['"]([A-Za-z_][A-Za-z0-9_]*)['"]""")


def header(path):
    for line in io.open(path, encoding='utf-8', errors='replace'):
        if line.startswith('#') or not line.strip():
            continue
        return [c.strip() for c in line.rstrip('\n').split('\t') if c.strip()]
    return []


def build_map(root='.'):
    ledgers = {}
    for p in sorted(glob.glob(os.path.join(root, 'docs', '*.tsv'))):
        cols = header(p)
        if cols:
            ledgers[os.path.relpath(p, root)] = cols
    readers = {}
    for t in sorted(glob.glob(os.path.join(root, 'tools', '*.py'))):
        text = io.open(t, encoding='utf-8', errors='replace').read()
        names = set(QUOTED.findall(text))
        base = os.path.basename(t)
        for ledger, cols in ledgers.items():
            if os.path.basename(ledger) not in text:
                continue
            for c in cols:
                if c in names:
                    readers.setdefault((ledger, c), set()).add(base)
    return readers


def tier(n):
    """How a shared cell is handled, by how many gates read it.

    2-3   run them all: small enough to do by hand, and where the real gain is.
    4-10  run them all, but through `--run`, so nobody copies a list by hand.
    11+   not a cell any more, a contract: its shape belongs in docs/DISPATCH-COLUMNS.md with one
          conformance test that reads that spec. Fifty-one runs is not a test, it is a way of
          hiding that there is none.
    """
    if n <= 1:
        return 'single'
    if n <= 3:
        return '2-3'
    if n <= 10:
        return '4-10'
    return '11+'


def report(readers, show_all):
    rows = sorted(((ledger, col, sorted(rs)) for (ledger, col), rs in readers.items()),
                  key=lambda r: (-len(r[2]), r[0], r[1]))
    shared = [r for r in rows if len(r[2]) > 1]
    for ledger, col, rs in (rows if show_all else shared):
        print('%s\t%s\t%s' % (ledger, col, ','.join(rs)))
    by_tier = {}
    for _l, _c, rs in rows:
        by_tier[tier(len(rs))] = by_tier.get(tier(len(rs)), 0) + 1
    print('# columns=%d shared=%d single=%d tiers: 2-3=%d 4-10=%d 11+=%d'
          % (len(rows), len(shared), by_tier.get('single', 0), by_tier.get('2-3', 0),
             by_tier.get('4-10', 0), by_tier.get('11+', 0)))
    return shared


def selftest():
    import tempfile
    d = tempfile.mkdtemp()
    os.makedirs(os.path.join(d, 'docs'))
    os.makedirs(os.path.join(d, 'tools'))
    io.open(os.path.join(d, 'docs', 'L.tsv'), 'w', encoding='utf-8').write(
        'card\tbuild\tnote\nx\t\t\n')
    io.open(os.path.join(d, 'tools', 'g1.py'), 'w', encoding='utf-8').write(
        "p='docs/L.tsv'\nrow={}\nrow.get('build')\n")
    io.open(os.path.join(d, 'tools', 'g2.py'), 'w', encoding='utf-8').write(
        "p='docs/L.tsv'\nrow={}\nrow['build']\nrow['note']\n")
    io.open(os.path.join(d, 'tools', 'g3.py'), 'w', encoding='utf-8').write(
        "p='docs/other.tsv'\nrow['build']\n")
    r = build_map(d)
    ok = True
    for (ledger, col), want in ((('docs/L.tsv', 'build'), {'g1.py', 'g2.py'}),
                                (('docs/L.tsv', 'note'), {'g2.py'})):
        got = r.get((ledger, col), set())
        good = got == want
        ok = ok and good
        print('%s %s:%s -> %s (want %s)' % ('OK  ' if good else 'FAIL', ledger, col,
                                            ','.join(sorted(got)), ','.join(sorted(want))))
    leaked = [k for k in r if k[1] == 'build' and 'g3.py' in r[k]]
    ok = ok and not leaked
    print('%s a gate that names another ledger does not contribute' % ('OK  ' if not leaked else 'FAIL'))
    print('SELFTEST ' + ('OK' if ok else 'FAIL'))
    return 0 if ok else 1


def run_cell(root, ledger, column):
    """Run every literal reader of one cell, one after another, and count.

    A reader that refuses without a push context is not a failure of the cell: its rc is printed
    per script and the caller reads the line. What this buys is that tier 4-10 has ONE command,
    because a rule whose command nobody remembers is a wish.
    """
    readers = build_map(root)
    key = None
    for k in readers:
        if os.path.basename(k[0]) == os.path.basename(ledger) and k[1] == column:
            key = k
            break
    names = sorted(readers.get(key, set())) if key else []
    if not names:
        print('CELL_READERS_RUN ledger=%s column=%s scripts=0 note=no-literal-readers' % (ledger, column))
        return 0
    failed = 0
    for n in names:
        rc = subprocess.call([sys.executable, os.path.join(root, 'tools', n)], cwd=root)
        print('  %-44s rc=%d' % (n, rc))
        failed += 1 if rc else 0
    print('CELL_READERS_RUN ledger=%s column=%s scripts=%d nonzero_rc=%d tier=%s'
          % (ledger, column, len(names), failed, tier(len(names))))
    return 0


if __name__ == '__main__':
    args = sys.argv[1:]
    if args and args[0] == '--selftest':
        sys.exit(selftest())
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if '--run' in args:
        i = args.index('--run')
        sys.exit(run_cell(root, args[i + 1], args[i + 2]))
    readers = build_map(root)
    shared = report(readers, '--all' in args)
    if '--tsv' in args:
        out = args[args.index('--tsv') + 1]
        rev = ''
        try:
            rev = subprocess.check_output(['git', 'rev-parse', '--short', 'HEAD'],
                                          cwd=root).decode().strip()
        except Exception:
            rev = 'unknown'
        with io.open(out, 'w', encoding='utf-8') as f:
            shared_n = sum(1 for rs in readers.values() if len(rs) > 1)
            f.write('# generated by tools/cell-readers.py at %s; regenerate, do not hand-edit\n' % rev)
            f.write('# %d of %d columns are read by more than one script: this ledger surface is shared, '
                    'not owned cell by cell.\n' % (shared_n, len(readers)))
            f.write('# readers are found by literal name only: a gate that reads a column through a '
                    'computed name is not in this map.\n')
            f.write('# tiers: 2-3 run them all; 4-10 run them all with `tools/cell-readers.py --run '
                    '<ledger> <column>`; 11+ is a contract - its shape belongs in '
                    'docs/DISPATCH-COLUMNS.md with one conformance test, not in N runs.\n')
            f.write('ledger\tcolumn\treaders\tcount\ttier\n')
            for (ledger, col), rs in sorted(readers.items()):
                f.write('%s\t%s\t%s\t%d\t%s\n' % (ledger, col, ','.join(sorted(rs)),
                                                     len(rs), tier(len(rs))))
        print('# wrote %s' % out)
