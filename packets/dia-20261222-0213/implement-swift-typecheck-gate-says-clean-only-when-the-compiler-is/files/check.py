#!/usr/bin/env python3
"""implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is: the gate runs the compiler and never guesses."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
gate = (root / 'files' / 'gate' / 'swift-typecheck-gate.sh').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('keeps-the-gate-type-checks-with-the-compiler',
      '-typecheck' in gate,
      'the gate runs the compiler, it does not read the source for shapes')

check('keeps-the-gate-says-clean-only-on-silence',
      'TEMIZ' in gate and 'non-zero-exit-without-diagnostic' in gate,
      'a non-zero exit with no classified diagnostic is a failure, never TEMIZ')
sys.exit(1 if fails else 0)
