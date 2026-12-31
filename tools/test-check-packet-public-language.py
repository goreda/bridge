#!/usr/bin/env python3
"""The prose-scope fix's own proof, and the negative arm main asked for on 2026-12-31 10:16.

main: "ya kapi paketin gercekten tasidigi prose dosyasini okusun ... kapiyi susturmak icin kapsam genisletme,
okudugu dosya sayisi artmali. Negatif kolu da olsun: SPEC.md tasimayan bir paket bugun 0 okumamali."

Four arms, each a packet directory built here:
  1. NEGATIVE ARM, the one that was broken: a packet whose MANIFEST lists TASK.md and no SPEC.md must be READ
     (files_read >= 1). Before 2026-12-31 the same packet measured files_read=0 and printed NOTHING_TO_MEASURE.
  2. a packet cut today whose TASK.md names the module and its imports -> RED, and the card is named.
  3. the same packet cut before 2026-12-31 (the date TASK.md came into scope) -> excused BY DATE, rc=0, the
     excuse printed with the date - not blessed into the baseline, which may only shrink.
  4. a packet that carries no prose at all -> NOTHING_TO_MEASURE, rc=2: a real zero is still a zero, and a
     --packet run that read nothing has not passed (--changed returns 0 for the same zero, which prepush needs).
The real fixture packet packets/dia-20261231-0855/pack-stream-inventory-fixtures is the fifth arm when it is
present: it is the packet that exposed this, and it must read its TASK.md.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, 'check-packet-public-language.py')
ROOT = os.path.dirname(HERE)
fails = 0

FP = 'The change sits in the module that imports FoundationNetworking and links against a C atomics module.\n'


def packet(base, dia, card, manifest, files):
    p = os.path.join(base, 'packets', dia, card)
    os.makedirs(p, exist_ok=True)
    with open(os.path.join(p, 'MANIFEST.tsv'), 'w') as fh:
        fh.write('path\tbytes\n' + ''.join('%s\t1\n' % m for m in manifest))
    for rel, text in files.items():
        full = os.path.join(p, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        open(full, 'w').write(text)
    return p


def run(p):
    r = subprocess.run([sys.executable, GATE, '--packet', p], capture_output=True, text=True)
    last = [l for l in r.stdout.splitlines() if l.strip()]
    return r.returncode, r.stdout, (last[-1] if last else '')


def arm(name, cond, detail=''):
    global fails
    print(('OK ' if cond else 'FAIL ') + name + ('' if cond else ': ' + detail[:220]))
    if not cond:
        fails += 1


base = tempfile.mkdtemp(prefix='pl-scope-')
try:
    # 1. the negative arm: TASK.md and no SPEC.md
    p1 = packet(base, 'dia-20261231-1200', 'card-task-only', ['TASK.md'], {'TASK.md': 'Do the thing.\n'})
    rc, out, last = run(p1)
    arm('a packet with TASK.md and no SPEC.md is READ (files_read >= 1)',
        'files_read=0' not in last and rc == 0, 'rc=%d last=%s' % (rc, last))

    # 2. a new cut that names the module -> RED
    p2 = packet(base, 'dia-20261231-1200', 'card-leaks', ['TASK.md'], {'TASK.md': FP})
    rc, out, last = run(p2)
    arm('a card cut today whose TASK.md names the module is RED and named',
        rc == 1 and 'card-leaks' in out and 'FINGERPRINT' in out, 'rc=%d last=%s' % (rc, last))

    # 3. the same text, cut before the rule -> excused by date, not baselined
    p3 = packet(base, 'dia-20261220-1200', 'card-old', ['TASK.md'], {'TASK.md': FP})
    rc, out, last = run(p3)
    arm('the same language in a packet cut before 2026-12-31 is excused BY DATE (rc=0, date printed)',
        rc == 0 and 'BASELINED_BY_DATE' in out and 'card-old' in out, 'rc=%d last=%s' % (rc, last))

    # 4. no prose at all -> a real zero
    p4 = packet(base, 'dia-20261231-1200', 'card-binary', ['files/a.mkv'], {'files/a.mkv': 'not prose\n'})
    rc, out, last = run(p4)
    # rc=2 here is the gate's own contract: a --packet run that read nothing has not passed. The --changed run
    # returns 0 for the same zero, because prepush calls it on pushes that carry no packet (measured in the round).
    arm('a packet that carries no prose is still NOTHING_TO_MEASURE, rc=2 (the --packet contract)',
        rc == 2 and 'NOTHING_TO_MEASURE' in last, 'rc=%d last=%s' % (rc, last))

    # 5. the packet that exposed the defect
    real = os.path.join(ROOT, 'packets', 'dia-20261231-0855', 'pack-stream-inventory-fixtures')
    if os.path.isdir(real):
        rc, out, last = run(real)
        arm('the fixture pack that exposed this now reads its card (measured=1, findings=0)',
            rc == 0 and 'measured=1' in last and 'findings=0' in last, 'rc=%d last=%s' % (rc, last))
    else:
        arm('the fixture pack that exposed this is not in this tree, so that arm did not run', False,
            'packet absent')
finally:
    shutil.rmtree(base, ignore_errors=True)

print('checks=%d fails=%d' % (5, fails))
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
