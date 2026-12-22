#!/usr/bin/env python3
"""implement-typecheck-gate-temiz-means-the-compiler-said-nothing: TEMIZ only when the compiler said nothing."""
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
gate = (root / 'files' / 'gate' / 'typecheck-gate.sh').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-warnings-are-reported-and-counted',
      'WARN=' in gate and 'WARNS %s %s' in gate and 'WARNS' in gate,
      'a warning line is matched and the run reports WARNS <n> <tag>')

check('keeps-temiz-only-on-silence',
      'echo "TEMIZ $tag"' in gate and 'if [ -n "$warns" ]; then\n        return 0\n    fi' in gate,
      'TEMIZ is reached only when there is no warning and no error')

check('keeps-an-unclassified-error-names-itself',
      'GATE unclassified-error $tag' in gate,
      'an error with no location still names itself')
sys.exit(1 if fails else 0)
