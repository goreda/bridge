#!/usr/bin/env python3
"""implement-a-budget-refusal-is-its-own-answer: the capture must show the probe's answers - the status the server gave,
what the probe reported and whether it retried."""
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
allowed = [c for c in calls if f(c, 'answer') == 'allowed']
refused = [c for c in calls if f(c, 'answer') == 'refused']
check('keeps-the-capture-carries-its-own-evidence',
      ev and declared == len(calls) and allowed and refused,
      'the capture declares its own row count and carries an allowed and a refused call: %s'
      % ('no EVIDENCE row' if not evidence
         else ('declared %s rows, %d CALL lines' % (declared, len(calls)) if declared != len(calls)
               else 'declared=%d calls=%d allowed=%d refused=%d' % (declared, len(calls), len(allowed), len(refused)))))

bad = []
for c in calls:
    if f(c, 'status') == '429' and f(c, 'throttled') != 'yes':
        bad.append('%s status=429 throttled=%s' % (f(c, 'idx'), f(c, 'throttled')))
check('keeps-a-budget-refusal-is-named',
      ev and not bad,
      'a budget refusal is reported as its own fact instead of an answer with nothing set: %s'
      % ('; '.join(bad) or 'the budget refusal is named'))

bad = []
for c in calls:
    if f(c, 'status') == '429' and f(c, 'retried') != 'no':
        bad.append('%s status=429 retried=%s' % (f(c, 'idx'), f(c, 'retried')))
check('keeps-a-budget-refusal-is-not-retried',
      ev and not bad,
      'a server budget signal is not spent as a transient hint: %s'
      % ('; '.join(bad) or 'the budget refusal was not retried'))

bad = []
for c in calls:
    status = f(c, 'status')
    if f(c, 'answer') == 'refused' and status not in ('429', '500', '408') and f(c, 'retried') != 'yes':
        bad.append('%s status=%s retried=%s' % (f(c, 'idx'), status, f(c, 'retried')))
check('keeps-an-unread-refusal-is-retried',
      ev and not bad,
      'a refusal the probe cannot read is retried inside its own budget: %s'
      % ('; '.join(bad) or 'the unread refusal was retried'))

NEUTRAL = [r'[A-Za-z][A-Za-z0-9_-]*-mac', r':\d{1,4}\b', r'\.(swift|js|mjs)\b', r'\b[0-9a-f]{40}\b', r'\b[0-9a-f]{64}\b', r'kind\s*=', r'integrity\s*==']
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      ev and neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
