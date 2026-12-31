#!/usr/bin/env python3
"""The weekly count's own proof: it reads the column, and the seed test says the number does not move with a directory.

main, 2026-12-24: "kabul bir DIZININ VARLIGI degil, YAZILI bir kayittir ... tohum kaniti: returns dizini silinince sayim
degismemeli." Four arms, on a fixture ledger:
  1. a return directory that exists with NO returned_at -> n=0. The directory is not the record.
  2. the same row carrying returned_at inside the window -> n=1.
  3. the return directory DELETED and the column untouched -> still n=1. This is the seed test.
  4. a row whose returned_at is outside the window -> not counted.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, 'returns-arrived.py')
fails = 0


def arm(name, cond, detail=''):
    global fails
    print(('OK ' if cond else 'FAIL ') + name + ('' if cond else ': ' + detail[:200]))
    if not cond:
        fails += 1


def count(ledger, since='2026-12-24'):
    r = subprocess.run([sys.executable, TOOL, '--dispatch', ledger, '--since', since], capture_output=True, text=True)
    first = [l for l in r.stdout.splitlines() if l.startswith('RETURNS_ARRIVED')]
    return r.returncode, (first[0] if first else ''), r.stdout


base = tempfile.mkdtemp(prefix='arrived-')
try:
    ledger = os.path.join(base, 'DISPATCH.tsv')
    with open(ledger, 'w') as fh:
        fh.write('card\tlab\tstatus\treturned_at\n')
        fh.write('c-arrived\t1ns\treturned\t\n')          # a return that is on disk, not in the record
        fh.write('c-old\t1ns\treturned\t2026-11-01T10:00:00+03:00\n')
    returns = os.path.join(base, 'returns', 'c-arrived')
    os.makedirs(returns)
    open(os.path.join(returns, 'ANSWER.md'), 'w').write('the bytes of a return\n')

    rc, line, _ = count(ledger)
    arm('a return directory with no returned_at is NOT counted (n=0)', rc == 0 and ' n=0 ' in line, line)

    rows = open(ledger).read().replace('c-arrived\t1ns\treturned\t\n',
                                       'c-arrived\t1ns\treturned\t2026-12-30T09:09:00+03:00\n')
    open(ledger, 'w').write(rows)
    rc, line, _ = count(ledger)
    arm('the same row with returned_at inside the window is counted (n=1, and the row is named)',
        rc == 0 and ' n=1 ' in line and 'c-arrived' in line, line)

    shutil.rmtree(returns)
    rc, line, _ = count(ledger)
    arm('SEED TEST: the return directory deleted, the column untouched -> still n=1',
        rc == 0 and ' n=1 ' in line and 'c-arrived' in line, line)

    rc, line, _ = count(ledger, since='2026-12-31')
    arm('a row whose returned_at is outside the window is not counted', rc == 0 and ' n=0 ' in line, line)
finally:
    shutil.rmtree(base, ignore_errors=True)

print('checks=4 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
