#!/usr/bin/env python3
"""The generated column table and the writer gate's loud failure, measured rather than asserted.

Two claims, one file, because they are the same defect seen twice: a document or a gate that answers about a column
by a fact other than the column's own name.

  1. tools/dispatch-columns.py writes the table in docs/DISPATCH-COLUMNS.md from docs/DISPATCH.tsv's header, and
     --check is red when the two disagree. Arms: in sync -> OK; a column appended without the doc -> STALE; no block
     at all -> MISSING; and --write then --check -> OK (the writer and the checker are one tool).
  2. check-accepted-has-a-writer.py asks for `writer` and `integrator` BY NAME and refuses loudly when the ledger does
     not carry one, instead of judging nothing and reading as NOT_APPLICABLE. Arm: a header without `writer` -> rc 2
     and ACCEPTED_WRITER_COLUMN_MISSING naming it.

Each arm runs the real tool in a temp directory. Exit 0 only when every arm holds; prints SELFTEST_OK last.
"""
from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
COLS = HERE / 'dispatch-columns.py'
WRITER = HERE / 'check-accepted-has-a-writer.py'

fails = []


def run(cmd, cwd):
    p = subprocess.run(cmd, cwd=str(cwd), capture_output=True, text=True, timeout=120)
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    return p.returncode, (lines[-1] if lines else ''), p.stdout


def arm(name, ok, detail):
    print(('ARM_OK   ' if ok else 'ARM_FAIL ') + name + ' - ' + detail)
    if not ok:
        fails.append(name)


def fixture(root, header, doc_text):
    d = Path(root)
    (d / 'docs').mkdir(parents=True, exist_ok=True)
    (d / 'docs' / 'DISPATCH.tsv').write_text('\t'.join(header) + '\nG-000\t1ns\n', encoding='utf-8')
    (d / 'docs' / 'DISPATCH-COLUMNS.md').write_text(doc_text, encoding='utf-8')
    return d


def main():
    tmp = tempfile.mkdtemp(prefix='cols-')
    try:
        header = ['card', 'lab', 'writer', 'integrator', 'returned_at']
        doc = '# DISPATCH.tsv columns\n\nprose\n'
        d = fixture(tmp + '/missing', header, doc)
        rc, last, _ = run([sys.executable, str(COLS)], d)
        arm('columns/no-block-is-red', rc == 1 and 'DISPATCH_COLUMNS_MISSING' in last, 'rc=%d %s' % (rc, last[:70]))

        rc, last, _ = run([sys.executable, str(COLS), '--write'], d)
        arm('columns/write', rc == 0 and 'DISPATCH_COLUMNS_WRITTEN' in last, 'rc=%d %s' % (rc, last[:70]))

        rc, last, _ = run([sys.executable, str(COLS)], d)
        arm('columns/write-then-check-ok', rc == 0 and 'DISPATCH_COLUMNS_OK' in last, 'rc=%d %s' % (rc, last[:70]))

        # a column appended to the ledger without the doc: the table is stale and the push must carry it.
        with open(d / 'docs' / 'DISPATCH.tsv', 'w', encoding='utf-8') as fh:
            fh.write('\t'.join(header + ['brand_new']) + '\nG-000\t1ns\n')
        rc, last, _ = run([sys.executable, str(COLS)], d)
        arm('columns/appended-column-is-stale', rc == 1 and 'DISPATCH_COLUMNS_STALE' in last
            and 'brand_new' in last, 'rc=%d %s' % (rc, last[:90]))

        # the writer gate: a ledger with no `writer` column refuses by name, it does not judge nothing.
        d2 = fixture(tmp + '/nowriter', ['card', 'lab', 'integrator'], doc)
        (d2 / 'docs' / 'DISPATCH.tsv').write_text('card\tlab\tintegrator\nG-000\t1ns\tdesk\n', encoding='utf-8')
        rc, last, _ = run([sys.executable, str(WRITER)], d2)
        arm('writer/column-missing-is-loud', rc == 2 and 'ACCEPTED_WRITER_COLUMN_MISSING' in last
            and 'writer' in last, 'rc=%d %s' % (rc, last[:90]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if fails:
        print('SELFTEST_FAILED %d arm(s): %s' % (len(fails), ','.join(fails)))
        return 1
    print('SELFTEST_OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
