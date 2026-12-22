#!/usr/bin/env python3
"""implement-typecheck-gate-temiz-means-the-compiler-said-nothing: clean means the compiler said nothing; a warning run names its warnings, a progress line is not silence."""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'verdict-correct.txt'
rows = {}
for line in cap.read_text(encoding='utf-8').splitlines():
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    m = re.match(r'^RUN capture=(\S+) verdict=(.*) rc=(\d+)$', line)
    if m:
        rows[m.group(1)] = (m.group(2), int(m.group(3)))
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def verdict(name):
    return rows.get(name, ('', -1))


warn, warn_rc = verdict('warn-only')
err, err_rc = verdict('error')
unclass, unclass_rc = verdict('unclassified-error')
prog, prog_rc = verdict('progress-only')
clean, clean_rc = verdict('clean')

check('adds-a-warning-run-names-its-warnings',
      warn.startswith('WARNS 1 ') and 'TEMIZ' not in warn,
      'the warning-only capture answers WARNS 1 with its tag, not TEMIZ: %r' % warn)

check('keeps-warnings-alone-do-not-fail',
      warn_rc == 0,
      'a warning-only run keeps exit 0: rc=%d' % warn_rc)

check('keeps-a-located-error-still-fails',
      err.startswith('GATE ERROR') and err_rc != 0,
      'a located error is printed and the run fails: %r rc=%d' % (err, err_rc))

check('keeps-an-unclassified-error-still-fails',
      unclass.startswith('GATE unclassified-error ') and unclass_rc != 0,
      'an error with no location says GATE unclassified-error and fails: %r rc=%d' % (unclass, unclass_rc))

check('keeps-a-progress-line-is-not-silence',
      prog.startswith('GATE compiler-said-something ') and prog_rc != 0,
      'a build-progress line is not proof of silence: %r rc=%d' % (prog, prog_rc))

check('keeps-temiz-is-only-an-empty-silent-run',
      clean.startswith('TEMIZ ') and clean_rc == 0,
      'only the empty capture answers TEMIZ, with exit 0: %r rc=%d' % (clean, clean_rc))

check('keeps-the-card-names-its-base-by-bytes',
      'edb5472be95c0d0544f83d6191c9538b0d0ffdd30a6c3cb50e7ec198aaf892f9' in spec,
      'the SPEC names the synthetic base by sha256, not by a version number')
sys.exit(1 if fails else 0)
