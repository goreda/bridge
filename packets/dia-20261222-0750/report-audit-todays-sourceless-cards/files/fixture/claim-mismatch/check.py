#!/usr/bin/env python3
import sys
fails = 0
def check(name, ok):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s' % (name, 'PASS' if ok else 'FAIL'))
import pathlib
check('keeps-the-spec-is-readable', 'Claim:' in pathlib.Path('SPEC.md').read_text())
sys.exit(1 if fails else 0)
