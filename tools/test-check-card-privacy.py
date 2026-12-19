#!/usr/bin/env python3
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, 'tests', 'card-privacy')
CHECK = os.path.join(HERE, 'check-card-privacy.py')

def run(name):
    p = subprocess.run([sys.executable, CHECK, os.path.join(FIX, name)], capture_output=True, text=True)
    return p.returncode, p.stdout

fails = 0
for name, kind in (('good.md', None), ('bad-path.md', 'HOME_PATH'), ('bad-session.md', 'SESSION_ID'), ('bad-media.md', 'MEDIA_TAG')):
    rc, out = run(name)
    if kind is None:
        ok = rc == 0 and 'findings=0' in out
        print('OK %s passes' % name if ok else 'FAIL %s should pass: rc=%d %s' % (name, rc, out.strip()))
    else:
        ok = rc != 0 and kind in out
        print('OK %s refused on %s' % (name, kind) if ok else 'FAIL %s should fail on %s: rc=%d %s' % (name, kind, rc, out.strip()))
    if not ok:
        fails += 1
print('checks=4 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL'); sys.exit(1)
print('SELFTEST_OK')
