#!/usr/bin/env python3
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, 'tests', 'bridge-privacy')
CHECK = os.path.join(HERE, 'check-bridge-privacy.py')


def run(root):
    p = subprocess.run([sys.executable, CHECK, '--root', root], capture_output=True, text=True)
    return p.returncode, p.stdout


fails = 0
tmp = tempfile.mkdtemp()
for name in ('clean', 'dirty'):
    d = os.path.join(tmp, name)
    shutil.copytree(os.path.join(FIX, name), d)
    subprocess.run(['git', 'init', '-q', d], check=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], check=True)
    rc, out = run(d)
    if name == 'clean':
        ok = rc == 0 and 'findings=0' in out
        print('OK clean tree passes' if ok else 'FAIL clean tree should pass: rc=%d %s' % (rc, out.strip()))
    else:
        ok = rc != 0 and 'HOME_PATH=' in out and 'SESSION_ID=' in out and 'MEDIA_TAG=' in out
        print('OK dirty tree refused: %s' % out.strip().splitlines()[-1] if ok else 'FAIL dirty tree: rc=%d %s' % (rc, out.strip()))
    if not ok:
        fails += 1
shutil.rmtree(tmp, ignore_errors=True)
print('checks=2 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL'); sys.exit(1)
print('SELFTEST_OK')
