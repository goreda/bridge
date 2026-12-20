#!/usr/bin/env python3
"""Two-way test for the kind-cell gate: a blank cell fails, `unresolved` passes, empty input is refused."""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, '..', 'deliveries', 'gor-routed-kind-fill-20261220', 'check-kind-cell.py')
CHECK = os.path.normpath(CHECK)

INV = 'kind\tname\tcall site file:line\tvalue type\nproperty-set\tspeed\tarchive/gor/Sources/x.swift:1\tnumber\n'

def write(d, name, text):
    p = os.path.join(d, name)
    open(p, 'w', encoding='utf-8').write(text)
    return p

def run(routed, inv):
    p = subprocess.run([sys.executable, CHECK, routed, inv], capture_output=True, text=True)
    return p.returncode, p.stdout

fails = 0
def check(name, ok, out=''):
    global fails
    print(('OK %s' % name) if ok else ('FAIL %s: %s' % (name, out.strip())))
    if not ok:
        fails += 1

tmp = tempfile.mkdtemp()
try:
    inv = write(tmp, 'inv.tsv', INV)
    blank = write(tmp, 'blank.tsv', 'name\tinventory_type\toperation\tcall site\tstatus\nspeed\t\tproperty-mutate\tSources/x.swift:1\tstatic\n')
    filled = write(tmp, 'filled.tsv', 'name\tinventory_type\toperation\tcall site\tstatus\nspeed\tproperty-set\tproperty-mutate\tSources/x.swift:1\tstatic\n')
    unresolved = write(tmp, 'unres.tsv', 'name\tinventory_type\toperation\tcall site\tstatus\nspeed\tunresolved\tproperty-mutate\tSources/x.swift:1\tstatic\n')
    empty = write(tmp, 'empty.tsv', 'name\tinventory_type\toperation\tcall site\tstatus\n')

    rc, out = run(blank, inv)
    check('a blank kind cell fails the run', rc == 1 and 'EMPTY_KIND=1' in out, out)
    rc, out = run(filled, inv)
    check('a filled cell agrees and passes', rc == 0 and 'AGREES=1' in out, out)
    rc, out = run(unresolved, inv)
    check('unresolved is an answer, not a blank', rc == 0 and 'UNRESOLVED=1' in out, out)
    rc, out = run(empty, inv)
    check('no routed rows is refused as no input', rc == 1 and 'KIND_CELL_NO_INPUT' in out, out)
finally:
    import shutil
    shutil.rmtree(tmp, ignore_errors=True)

print('checks=4 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
