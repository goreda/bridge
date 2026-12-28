#!/usr/bin/env python3
"""The baseline-shrink check's own proof.

Three arms: an added entry is refused and named, a removed entry passes because shrinking is the direction the rule
wants, and a base that does not resolve is a NOT_RUN rather than a green - a run that cannot measure the direction has
measured nothing.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-baseline-shrinks.py')
fails = 0


def fixture(body):
    d = tempfile.mkdtemp()
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    open(os.path.join(d, 'base.txt'), 'w').write(body)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    subprocess.run(['git', '-C', d, '-c', 'user.email=f@l', '-c', 'user.name=f', 'commit', '-q', '-m', 'base'],
                   capture_output=True)
    return d


def run(d, *extra):
    p = subprocess.run([sys.executable, CHECK, '--base', 'HEAD'] + list(extra) + ['base.txt'], cwd=d,
                       capture_output=True, text=True)
    return p.returncode, p.stdout


d = fixture('# a baseline\npackets/a\npackets/b\n')
open(os.path.join(d, 'base.txt'), 'w').write('# a baseline\npackets/a\npackets/b\npackets/c\n')
rc, out = run(d)
ok = rc == 1 and 'BASELINE_ADDED packets/c' in out and 'BASELINE_SHRINK_RED' in out
print('OK an added baseline entry is refused and named' if ok else 'FAIL an added entry passed: rc=%d %s' % (rc, out.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

d = fixture('# a baseline\npackets/a\npackets/b\n')
open(os.path.join(d, 'base.txt'), 'w').write('# a baseline\npackets/a\n')
rc, out = run(d)
ok = rc == 0 and 'removed=1' in out and 'BASELINE_SHRINK_OK' in out
print('OK a removed baseline entry passes' if ok else 'FAIL a removal was refused: rc=%d %s' % (rc, out.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

d = fixture('# a baseline\npackets/a\n')
p = subprocess.run([sys.executable, CHECK, '--base', 'no-such-ref', 'base.txt'], cwd=d, capture_output=True, text=True)
ok = p.returncode == 2 and 'BASELINE_SHRINK_NOT_RUN' in p.stdout
print('OK a base that does not resolve is a NOT_RUN' if ok else 'FAIL an unresolvable base went green: rc=%d %s' % (p.returncode, p.stdout.strip()[:300]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

print('checks=3 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
