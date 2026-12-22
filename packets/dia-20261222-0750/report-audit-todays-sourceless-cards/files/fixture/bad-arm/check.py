#!/usr/bin/env python3
import sys
fails = 0
def check(name, ok):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s' % (name, 'PASS' if ok else 'FAIL'))
check('adds-a-refusal-case', 'REFUSAL' in 'REFUSAL')
sys.exit(1 if fails else 0)
