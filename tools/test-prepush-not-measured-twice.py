#!/usr/bin/env python3
"""test-prepush-not-measured-twice.py - does the twice rule fire for the right reason?

Main, 2026-12-31: `PREPUSH_NOT_MEASURED_TWICE` fired for thirteen gates on the first push that could fire it, because
the rule compared NAMES only. The fix is per-gate scope, and a fire count of zero cannot prove it - so the comparison
is extracted from the shipped script and run here against the two states it has to tell apart.

Arms:
  1. the same gate, the same reason, the gate's OWN scope empty both times -> does NOT fire
  2. the same gate, the same reason, a non-empty own scope both times    -> DOES fire
  3. the same gate, a DIFFERENT reason                                   -> does NOT fire
  4. a gate that was not not-measured last time                          -> does NOT fire

Usage: tools/test-prepush-not-measured-twice.py
Exit: 0 all arms held, 1 an arm failed.
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
PREPUSH = os.path.join(HERE, 'bridge-prepush.sh')


def compare_source():
    text = open(PREPUSH, encoding='utf-8').read()
    i = text.index('nm_compare() {')
    j = text.index('\n}\n', i) + 3
    return text[i:j]


fails = 0


def arm(name, prev, now, want):
    global fails
    src = ("#!/bin/sh\n" + compare_source()
           + "\nprintf 'OUT=%s\\n' \"$(nm_compare '" + prev + "' '" + now + "')\"\n")
    f = tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False, encoding='utf-8')
    f.write(src)
    f.close()
    os.chmod(f.name, 0o755)
    r = subprocess.run(['sh', f.name], capture_output=True, text=True)
    out = (r.stdout + r.stderr).strip()
    ok = ('OUT=%s' % want) in out
    print(('OK   %s' % name) if ok else ('FAIL %s: want OUT=%r got %r' % (name, want, out[-200:])))
    if not ok:
        fails += 1


arm('an empty own scope twice does not fire',
    'check-packet-manifest.py:reason=NOTHING_TO_MEASURE:empty',
    'check-packet-manifest.py:reason=NOTHING_TO_MEASURE:empty', '')
arm('a non-empty own scope with the same reason fires',
    'check-packet-manifest.py:reason=NOTHING_TO_MEASURE:nonempty',
    'check-packet-manifest.py:reason=NOTHING_TO_MEASURE:nonempty',
    'check-packet-manifest.py:reason=NOTHING_TO_MEASURE:nonempty')
arm('the same gate with a different reason does not fire',
    'check-verdict-source.py:reason=NOTHING_TO_MEASURE:nonempty',
    'check-verdict-source.py:reason=NOT_RUN:nonempty', '')
arm('a gate that was measured last time does not fire',
    'other-gate.py:reason=NOTHING_TO_MEASURE:nonempty',
    'check-verdict-source.py:reason=NOTHING_TO_MEASURE:nonempty', '')

print('checks=4 fails=%d' % fails)
print('PREPUSH_NOT_MEASURED_TWICE_TESTS_OK' if fails == 0 else 'PREPUSH_NOT_MEASURED_TWICE_TESTS_FAILED')
sys.exit(1 if fails else 0)
