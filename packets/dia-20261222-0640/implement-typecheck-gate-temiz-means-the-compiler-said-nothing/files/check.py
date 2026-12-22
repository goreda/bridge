#!/usr/bin/env python3
"""implement-typecheck-gate-temiz-means-the-compiler-said-nothing: the patch makes TEMIZ mean silence, and names its base by bytes."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
patch = (here / 'card.patch').read_text(encoding='utf-8')
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


check('adds-a-warning-only-run-is-not-temiz',
      "printf 'WARNS %s %s" in patch and "grep -c ." in patch,
      'the warning branch reports the warnings and the count, and returns before TEMIZ')

check('adds-a-non-empty-benign-run-is-not-temiz',
      'GATE compiler-said-something' in patch,
      'a capture that carries neither an error nor a warning is not proof of silence')

check('adds-an-unclassified-failure-still-fails',
      'GATE unclassified-error' in patch,
      'an error with no location still names itself and still fails')

check('keeps-temiz-is-printed-once-and-last',
      patch.count('echo "TEMIZ $tag"') == 1 and 'echo "TEMIZ $tag"' in patch.split('GATE compiler-said-something')[1],
      'one TEMIZ site, reachable only after the silence test')

check('keeps-the-card-names-its-base-by-bytes',
      '88a15228e17419468f3a36c7610d1bcc0c8c839c6b8432755c478ca13883719b' in spec,
      'the SPEC names the base gate by sha256, not by a version number')
sys.exit(1 if fails else 0)
