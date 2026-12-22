#!/usr/bin/env python3
"""implement-a-released-token-is-not-a-duplicate-commit: the capture must show the token ledger - what state a token was in,
what the caller asked for, and which answer came back."""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
evidence = [l for l in lines if l.startswith('EVIDENCE ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def f(row, key):
    return row.get(key) or ''


ev = bool(evidence) and len(calls) > 0
declared = None
if evidence:
    try:
        declared = int(evidence[0].split('rows=', 1)[1].split()[0])
    except (IndexError, ValueError):
        declared = None
accepted = [c for c in calls if f(c, 'answer') == 'committed']
refused = [c for c in calls if f(c, 'answer') != 'committed']
check('keeps-the-capture-carries-its-own-evidence',
      ev and declared == len(calls) and accepted and refused,
      'the capture declares its own row count and carries an accepted and a refused call: %s'
      % ('no EVIDENCE row' if not evidence
         else ('declared %s rows, %d CALL lines' % (declared, len(calls)) if declared != len(calls)
               else 'declared=%d calls=%d accepted=%d refused=%d' % (declared, len(calls), len(accepted), len(refused)))))

bad = []
for c in calls:
    if f(c, 'op') == 'commit' and f(c, 'state') == 'committed' and f(c, 'answer') != 'duplicateToken':
        bad.append('%s commit of a committed token answered %s' % (f(c, 'idx'), f(c, 'answer')))
check('keeps-a-second-commit-is-a-duplicate',
      ev and not bad,
      'committing a token that was already committed answers duplicateToken: %s'
      % ('; '.join(bad) or 'the second commit answered duplicateToken'))

bad = []
for c in calls:
    if f(c, 'op') == 'commit' and f(c, 'state') == 'released' and f(c, 'answer') != 'releasedToken':
        bad.append('%s commit of a released token answered %s' % (f(c, 'idx'), f(c, 'answer')))
check('keeps-a-commit-of-a-released-token-is-its-own-answer',
      ev and not bad,
      'committing a token that was already released answers its own refusal, not the duplicate one: %s'
      % ('; '.join(bad) or 'the commit of a released token answered releasedToken'))

bad = []
for c in calls:
    if f(c, 'op') == 'release' and f(c, 'state') == 'released' and f(c, 'answer') != 'duplicateToken':
        bad.append('%s release of a released token answered %s' % (f(c, 'idx'), f(c, 'answer')))
check('keeps-a-second-release-is-a-duplicate',
      ev and not bad,
      'releasing a token that was already released answers duplicateToken: %s'
      % ('; '.join(bad) or 'the second release answered duplicateToken'))

# The card's own neutrality, measured as shapes rather than as names: a label shaped like a product label, a line anchor, a
# source file name, a commit or blob digest, and a code assignment or comparison. No pattern writes a product name, so this
# file carries no identity of its own.
NEUTRAL = [
    r'[A-Za-z][A-Za-z0-9_-]*-mac',
    r':\d{1,4}\b',
    r'\.(swift|js|mjs)\b',
    r'\b[0-9a-f]{40}\b',
    r'\b[0-9a-f]{64}\b',
    r'kind\s*=',
    r'integrity\s*==',
]
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      ev and neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
