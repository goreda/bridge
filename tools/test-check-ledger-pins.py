#!/usr/bin/env python3
"""The ledger-pin gate's own proof.

Seven arms. The third is the legitimate work the refusal must not take away (rule 52): a row that records a pin the
reader cannot open, and says so with its date and its reason, passes. Without that arm the rule would demand that a
ledger about unpushed history either lie or be deleted.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-ledger-pins.py')
fails = 0
HEADER = 'path\tsource repo@sha\tcard\n'


def fixture(rows, ceiling=None, header=HEADER, head_decl=()):
    """A repository with one commit, a remote-tracking ref that points at it, a ledger, and an optional ceiling."""
    d = tempfile.mkdtemp()
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, '-c', 'user.email=f@l', '-c', 'user.name=f', 'commit', '-q', '--allow-empty', '-m', 'x'],
                   capture_output=True)
    head = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    subprocess.run(['git', '-C', d, 'update-ref', 'refs/remotes/origin/main', head], capture_output=True)
    os.makedirs(os.path.join(d, 'docs', 'bridge'), exist_ok=True)
    rows = [r.replace('{HEAD}', head) for r in rows]
    head_lines = ''.join(line + '\n' for line in head_decl)
    open(os.path.join(d, 'docs', 'CROUPIER.tsv'), 'w').write(head_lines + header + '\n'.join(rows) + '\n')
    if ceiling is not None:
        body = ['# fixture ceiling', 'ledger\tbare_unresolved\tmeasured']
        body += ['%s\t%d\t2026-12-28' % row for row in ceiling]
        open(os.path.join(d, 'docs', 'bridge', 'LEDGER-PIN-CEILING.tsv'), 'w').write('\n'.join(body) + '\n')
    return d, head


def run(d, *extra):
    p = subprocess.run([sys.executable, CHECK, os.path.join(d, 'docs', 'CROUPIER.tsv'), '--offline'] + list(extra),
                       capture_output=True, text=True)
    return p.returncode, p.stdout


def arm(name, d, want_rc, want, *extra):
    global fails
    rc, out = run(d, *extra)
    ok = rc == want_rc and all(w in out for w in want)
    print(('OK ' if ok else 'FAIL ') + name + ('' if ok else ': rc=%d out=%s' % (rc, out.strip()[:400])))
    if not ok:
        fails += 1
    shutil.rmtree(d, ignore_errors=True)


LEDGER = 'docs/CROUPIER.tsv'

# 1. a pin the reader can open passes.
d, head = fixture(['packets/a.md\tgoreda/bridge@{HEAD}\ta'], ceiling=[(LEDGER, 0)])
arm('a pin that resolves in the reader view passes', d, 0, ['resolved=1', 'LEDGER_PINS_OK'])

# 2. a bare pin that resolves nowhere is refused.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta'], ceiling=[(LEDGER, 0)])
arm('a bare pin that resolves nowhere is refused', d, 1, ['LEDGER_PIN_UNRESOLVED', 'LEDGER_PINS_GREW'])

# 3. the legitimate work: a named non-resolving reference with its date and its reason passes.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\tunresolved-pin(2026-12-28: the history was rewritten '
                   'and the pre-rewrite objects were never pushed)'], ceiling=[(LEDGER, 0)])
arm('a dated, reasoned non-resolving reference passes', d, 0, ['marked=1', 'bare_unresolved=0', 'LEDGER_PINS_OK'])

# 4. a marker with no date does not count as a named reference.
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\tunresolved-pin(history rewritten)'], ceiling=[(LEDGER, 0)])
arm('a marker without a date is not a named reference', d, 1, ['bare_unresolved=1'])

# 5. a ledger with no pin column is not a green.
d, head = fixture(['packets/a.md\tgoreda/bridge\ta'], ceiling=[(LEDGER, 0)], header='path\tsource\tcard\n')
arm('a ledger with no pin column is refused', d, 2, ['LEDGER_PINS_NO_COLUMN'])

# 6. the ceiling: standing debt does not block, and it may not grow.
DATED_H = 'path\tsource repo@sha\tcard\tplaced_at\n'
BULK_H = ['# bulk-marker-from 2026-12-28']
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 2)], header=DATED_H, head_decl=BULK_H)
arm('standing debt below its ceiling passes and names its slack', d, 0,
    ['LEDGER_PINS_CEILING_SLACK', 'covered_by_head=1', 'LEDGER_PINS_OK'])
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED_H, head_decl=BULK_H)
arm('standing debt exactly at its ceiling passes silently', d, 0, ['covered_by_head=1', 'LEDGER_PINS_OK'])
d, head = fixture(['packets/a.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00',
                   'packets/b.md\tgoreda/bridge@deadbeef2\tb\t2026-11-20T10:00:00+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED_H, head_decl=BULK_H)
arm('a ledger above its ceiling is refused', d, 1, ['covered_by_head=2', 'LEDGER_PINS_GREW', 'LEDGER_PINS_RED'])

# 7. a ledger with no ceiling row cannot pass unreviewed.
d, head = fixture(['packets/a.md\tgoreda/bridge@{HEAD}\ta'], ceiling=[])
arm('a ledger absent from the ceiling is refused', d, 1, ['LEDGER_PINS_NO_CEILING'])

# 8. the bulk marker and its date threshold: a row dated before the declaration is covered by the head, a row dated on
# or after it must carry its own marker, and a back-dated row cannot grow the covered count past its ceiling.
DATED = 'path\tsource repo@sha\tcard\tplaced_at\n'
BULK = ['# bulk-marker-from 2026-12-28']
d, head = fixture(['packets/old.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED, head_decl=BULK)
arm('a row dated before the bulk marker is covered by the head', d, 0,
    ['covered_by_head=1', 'bare_unresolved=0', 'LEDGER_PINS_OK'])

d, head = fixture(['packets/new.md\tgoreda/bridge@deadbeef1\ta\t2026-12-28T09:00:00+03:00'],
                  ceiling=[(LEDGER, 0)], header=DATED, head_decl=BULK)
arm('a row dated on the marker day must carry its own marker', d, 1,
    ['bare_unresolved=1', 'LEDGER_PIN_UNRESOLVED', 'LEDGER_PINS_RED'])

d, head = fixture(['packets/old.md\tgoreda/bridge@deadbeef1\ta\t2026-11-21T18:55:02+03:00',
                   'packets/older.md\tgoreda/bridge@deadbeef2\tb\t2026-11-20T10:00:00+03:00'],
                  ceiling=[(LEDGER, 1)], header=DATED, head_decl=BULK)
arm('a back-dated row cannot grow the covered count past its ceiling', d, 1,
    ['covered_by_head=2', 'LEDGER_PINS_COVERED_GREW', 'LEDGER_PINS_RED'])

print('checks=12 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
