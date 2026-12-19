#!/usr/bin/env python3
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, 'tests', 'card-headers')
CHECK = os.path.join(HERE, 'check-card-headers.py')

def run(name):
    p = subprocess.run([sys.executable, CHECK, os.path.join(FIX, name)], capture_output=True, text=True)
    return p.returncode, p.stdout

fails = 0
rc, out = run('good.md')
if rc != 0 or 'findings=0' not in out:
    print('FAIL good.md should pass: rc=%d %s' % (rc, out.strip())); fails += 1
else:
    print('OK good.md passes')
rc, out = run('bad-owner.md')
if rc == 0 or 'OWNER_FIELD' not in out:
    print('FAIL bad-owner.md should fail on OWNER_FIELD: rc=%d %s' % (rc, out.strip())); fails += 1
else:
    print('OK bad-owner.md refused: %s' % out.strip().splitlines()[0])
rc, out = run('bad-authority.md')
if rc == 0 or 'AUTHORITY_CLAIM' not in out:
    print('FAIL bad-authority.md should fail on AUTHORITY_CLAIM: rc=%d %s' % (rc, out.strip())); fails += 1
else:
    print('OK bad-authority.md refused: %s' % out.strip().splitlines()[0])
print('checks=3 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL'); sys.exit(1)
print('SELFTEST_OK')
