#!/usr/bin/env python3
"""check-filter-claim.py's four arms, each one a real document and the real gate.

Main, 2026-12-31 12:31: the gate must red a "filtered" claim that does not name both layers, and its own proof must be
able to go red. The four sentences below are the four states a document can be in:

  1. both layers named, the scan ran                        -> green
  2. both layers, and the container scan declared NOT run    -> green (the honest absence sentence)
  3. only the name filter named                              -> RED
  4. a claim with no layer named at all                      -> RED
  5. no claim at all (the word "filtered" in another sense)  -> green, and NOT a pass: nothing was judged

Arm 5 is the one that keeps the population a fact about the documents rather than about the regex: "a cell that holds
free text cannot be filtered" is not a claim about an archive.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, 'check-filter-claim.py')
fails = 0


def judge(text):
    d = tempfile.mkdtemp()
    try:
        p = os.path.join(d, 'DOC.md')
        open(p, 'w', encoding='utf-8').write(text)
        r = subprocess.run([sys.executable, GATE, p], capture_output=True, text=True)
        return r.returncode, r.stdout
    finally:
        shutil.rmtree(d, ignore_errors=True)


def arm(name, ok, detail=''):
    global fails
    print(('OK   ' if ok else 'FAIL ') + name + ('' if ok else ': ' + detail))
    if not ok:
        fails += 1


rc, out = judge('The archive is filtered: licensed fonts omitted. Both layers ran - a name filter over the file '
                'names, and a container attachment scan (check-media-attachments.py) over every media file.\n')
arm('both layers named passes', rc == 0 and 'FILTER_CLAIM_OK' in out, 'rc=%d %s' % (rc, out[-200:]))

rc, out = judge('The archive is filtered by file name: licensed fonts omitted. Container attachments were NOT scanned.\n')
arm('the honest absence sentence passes', rc == 0 and 'FILTER_CLAIM_OK' in out, 'rc=%d %s' % (rc, out[-200:]))

rc, out = judge('The archive is filtered: licensed fonts omitted. The filter looks at file names.\n')
arm('only the name layer is RED', rc == 1 and 'FILTER_CLAIM_ONE_LAYER' in out and 'container layer' in out,
    'rc=%d %s' % (rc, out[-200:]))

rc, out = judge('Licensed fonts were omitted by the filter before packing.\n')
arm('a claim with no layer is RED', rc == 1 and 'FILTER_CLAIM_ONE_LAYER' in out,
    'rc=%d %s' % (rc, out[-200:]))

rc, out = judge('The ledger is read by gates. A cell that holds free text cannot be filtered.\n')
arm('the word alone is not a claim, and is not a pass', rc == 0 and 'FILTER_CLAIM_NOTHING_TO_MEASURE' in out,
    'rc=%d %s' % (rc, out[-200:]))

print('checks=5 fails=%d' % fails)
print('FILTER_CLAIM_TESTS_OK' if fails == 0 else 'FILTER_CLAIM_TESTS_RED fails=%d' % fails)
sys.exit(1 if fails else 0)
