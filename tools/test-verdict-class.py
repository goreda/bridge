#!/usr/bin/env python3
"""test-verdict-class.py - the threshold's own arms.

2026-12-31 (main): the pre-push step now refuses a run that leaves no verdict line, and the threshold is one shell
function so it can be measured. Nine arms, and each one is a line a gate actually printed that night:

  1. `_OK`                      -> ok            (the pass word)
  2. `_RED`                     -> red           (the refusal word)
  3. `_NOTHING_TO_MEASURE`      -> not-measured  (a measured nothing is not a pass)
  4. `_NOT_APPLICABLE`          -> not-measured
  5. `_NOT_MEASURABLE`          -> not-measured  (the four `return 2` exits that printed no word until tonight)
  6. `verdict=OK`               -> ok            (the lowercase key form one gate already used)
  7. `verdict=RED`              -> red
  8. `SUPERSEDE_SELF_KNOWN_BAD` -> none          (counters and no verdict: the class that was read as a pass)
  9. an empty line              -> none          (the gate whose verdict prepush deleted with `>/dev/null`)

Usage: tools/test-verdict-class.py
Exit: 0 all arms held, 1 an arm failed.
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CLASSIFIER = os.path.join(HERE, 'verdict-class.sh')
ARMS = [
    ('DISPATCH_VERDICT_OK measured=1089 rows findings=0', 'ok'),
    ('LANDED_CLAIMS_RED landed_without_verification=1', 'red'),
    ('CARD_MEASURED_AT_NOTHING no packet in this push', 'not-measured'),
    ('ACCEPTANCE_NAMES_DIR_NOT_APPLICABLE scope=--changed', 'not-measured'),
    ('LEDGER_PINS_NOT_MEASURABLE the run above says why', 'not-measured'),
    ('verdict=OK queue_admission packets=0 judged=0', 'ok'),
    ('verdict=RED queue_admission red=2', 'red'),
    ('SUPERSEDE_SELF_KNOWN_BAD rows=4 known=4 new=0', 'none'),
    ('', 'none'),
]
fails = 0
for line, want in ARMS:
    r = subprocess.run(['sh', CLASSIFIER, line], capture_output=True, text=True)
    got = r.stdout.strip()
    ok = got == want
    if ok:
        print('OK   %-52s -> %s' % (repr(line[:52]), got))
    else:
        print('FAIL %-52s -> %s (want %s)' % (repr(line[:52]), got or '(empty)', want))
    if not ok:
        fails += 1
print('checks=%d fails=%d' % (len(ARMS), fails))
print('VERDICT_CLASS_TESTS_OK' if fails == 0 else 'VERDICT_CLASS_TESTS_FAILED')
sys.exit(1 if fails else 0)
