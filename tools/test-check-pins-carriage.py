#!/usr/bin/env python3
"""The pins-carriage gate's own proof.

Two arms, and the first is the legitimate work the refusal must not take away: a write to the private store still
happens. The second is the refusal: a write target inside this public repository is a stop, exit 2, and nothing is
written - the tool does not write and then fail (rule 58).
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-pins-carriage.py')
ROOT = os.path.dirname(HERE)
fails = 0

out = os.path.join(tempfile.mkdtemp(), 'pins-carriage.tsv')
p = subprocess.run([sys.executable, CHECK, '--write', out], capture_output=True, text=True)
ok = p.returncode in (0, 1) and os.path.exists(out)
print('OK a write outside the repository happens (rows=%d)' % (sum(1 for _ in open(out)) - 1) if ok
      else 'FAIL a write outside the repository was refused or wrote nothing: rc=%d %s' % (p.returncode, p.stdout.strip()))
if not ok:
    fails += 1

inside = os.path.join(ROOT, 'docs', 'bridge', 'PINS-CARRIAGE-test-should-not-exist.tsv')
p = subprocess.run([sys.executable, CHECK, '--write', inside], capture_output=True, text=True)
ok = p.returncode == 2 and 'PINS_CARRIAGE_WRITE_REFUSED' in p.stdout and not os.path.exists(inside)
print('OK a write inside the repository is refused and writes nothing' if ok
      else 'FAIL a write inside the repository was allowed or left a file: rc=%d exists=%s %s'
           % (p.returncode, os.path.exists(inside), p.stdout.strip()))
if not ok:
    fails += 1

print('checks=2 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
