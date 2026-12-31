#!/usr/bin/env python3
"""The pins-debt ceiling's own proof: the two arms main asked for, measured rather than claimed.

main, 2026-12-31 10:03: "Negatif kol olculecek: pin_rowsu 247 yapan bir mutasyon RED vermeli, 246'da PASS. Ikisi de
olculmeden 'baglandi' denmeyecek."

Six arms. The first four judge a fixture tree built here, so the numbers are the test's and not today's:
  1. 246 rows against a 246 baseline  -> PINS_CARRIAGE_CEILING_OK, exit 0
  2. 247 rows against a 246 baseline  -> PINS_CARRIAGE_CEILING_RED, exit 1, growth=1 named
  3. 245 rows against a 246 baseline  -> PINS_CARRIAGE_CEILING_OK, exit 0 (a fall is never punished)
  4. a baseline that is not there     -> PINS_CARRIAGE_CEILING_RED, exit 1 (judging nothing is not a pass)
The last two are the writer's rule that a baseline may only fall:
  5. --write-baseline at 245 over 246  -> written, exit 0, the file now carries 245
  6. --write-baseline at 247 over 246  -> refused, exit 2, the file still carries 246
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-pins-carriage.py')
fails = 0


def tree(n, baseline=None):
    """A fixture with n packets, each carrying one pins.tsv row that claims a file it does not ship."""
    root = tempfile.mkdtemp(prefix='pins-ceiling-')
    for i in range(n):
        pkt = os.path.join(root, 'packets', 'dia-20260101-0000', 'card-%03d' % i)
        os.makedirs(os.path.join(pkt, 'files'))
        open(os.path.join(pkt, 'MANIFEST.tsv'), 'w').write('path\tbytes\n')
        open(os.path.join(pkt, 'files', 'pins.tsv'), 'w').write(
            'pins/0001\tfiles/missing-%03d.swift\tsource line for card %d\n' % (i, i))
    path = os.path.join(root, 'baseline.tsv')
    if baseline is not None:
        open(path, 'w').write('pin_rows\t%d\tpopulation=0\tset_at=fixture\tset_by=test\n' % baseline)
    return root, path


def run(root, *args):
    p = subprocess.run([sys.executable, CHECK, '--root', root] + list(args), capture_output=True, text=True)
    last = [l for l in p.stdout.splitlines() if l.strip()]
    return p.returncode, (last[-1] if last else ''), p.stdout


def arm(name, cond, detail):
    global fails
    print(('OK ' if cond else 'FAIL ') + name + ('' if cond else ': ' + detail))
    if not cond:
        fails += 1


root, base = tree(246, 246)
rc, last, _ = run(root, '--ceiling', base)
arm('246 rows over a 246 baseline is OK (exit 0, _CEILING_OK)',
    rc == 0 and 'PINS_CARRIAGE_CEILING_OK' in last and 'pin_rows=246' in last and 'baseline=246' in last,
    'rc=%d last=%s' % (rc, last))

root2, base2 = tree(247, 246)
rc, last, _ = run(root2, '--ceiling', base2)
arm('247 rows over a 246 baseline is RED (exit 1, growth=1 named)',
    rc == 1 and 'PINS_CARRIAGE_CEILING_RED' in last and 'pin_rows=247' in last and 'growth=1' in last,
    'rc=%d last=%s' % (rc, last))

root3, base3 = tree(245, 246)
rc, last, _ = run(root3, '--ceiling', base3)
arm('245 rows over a 246 baseline is OK (a fall is never punished)',
    rc == 0 and 'PINS_CARRIAGE_CEILING_OK' in last and 'room=1' in last,
    'rc=%d last=%s' % (rc, last))

root4, missing = tree(246, None)
rc, last, _ = run(root4, '--ceiling', missing)
arm('an absent baseline is RED (exit 1, baseline_absent named)',
    rc == 1 and 'PINS_CARRIAGE_CEILING_RED' in last and 'baseline_absent' in last,
    'rc=%d last=%s' % (rc, last))

root5, base5 = tree(245, 246)
rc, last, _ = run(root5, '--write-baseline', base5, '--set-by', 'selftest')
wrote = open(base5).read().split('\t')[1] if os.path.exists(base5) else 'absent'
arm('--write-baseline at 245 over 246 lowers it to 245',
    rc == 0 and 'PINS_CARRIAGE_BASELINE_OK' in last and 'wrote=yes' in last and wrote == '245',
    'rc=%d last=%s file=%s' % (rc, last, wrote))

root6, base6 = tree(247, 246)
rc, last, _ = run(root6, '--write-baseline', base6, '--set-by', 'selftest')
kept = open(base6).read().split('\t')[1] if os.path.exists(base6) else 'absent'
arm('--write-baseline at 247 over 246 is refused and leaves the file at 246',
    rc == 2 and 'PINS_CARRIAGE_BASELINE_RED' in last and kept == '246',
    'rc=%d last=%s file=%s' % (rc, last, kept))

print('checks=6 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
