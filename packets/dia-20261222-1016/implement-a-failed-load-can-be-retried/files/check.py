#!/usr/bin/env python3
"""implement-a-failed-load-can-be-retried: the capture must show the load path - which attempt a call joined or
started, what the memo held after it, and what the caller was told."""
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


def field(row, key):
    return row.get(key) or ''


ev = bool(evidence) and len(calls) > 0
declared = None
if evidence:
    try:
        declared = int(evidence[0].split('rows=', 1)[1].split()[0])
    except (IndexError, ValueError):
        declared = None

kinds = {f: [c for c in calls if field(c, 'fetch') == f] for f in ('fail', 'ok', 'pending')}
missing = [f for f in ('fail', 'ok', 'pending') if not kinds[f]]
check('keeps-the-capture-carries-its-own-evidence',
      ev and declared == len(calls) and not missing,
      'the capture declares its own row count and carries one row of each kind: %s'
      % ('no EVIDENCE row' if not evidence
         else ('declared %s rows, %d CALL lines' % (declared, len(calls)) if declared != len(calls)
               else ('no row for %s' % ','.join(missing) if missing else 'declared=%d calls=%d' % (declared, len(calls))))))

bad = []
for c in kinds['fail']:
    if field(c, 'memoAfter') != 'cleared':
        bad.append('%s fetch=fail memoAfter=%s' % (field(c, 'idx'), field(c, 'memoAfter')))
check('keeps-a-failed-load-clears-the-memo',
      ev and not bad,
      'a failed load leaves no attempt behind to answer the next call: %s'
      % ('; '.join(bad) or 'every failed load cleared the memo'))

bad = []
for c in kinds['fail']:
    if field(c, 'ready') != 'no' or field(c, 'outcome') != 'failed':
        bad.append('%s ready=%s outcome=%s' % (field(c, 'idx'), field(c, 'ready'), field(c, 'outcome')))
check('keeps-a-failed-load-is-not-readiness',
      ev and not bad,
      'a load that did not answer is not announced as readiness: %s'
      % ('; '.join(bad) or 'every failed load answered failed and ready=no'))

bad = []
for c in kinds['fail']:
    if field(c, 'caller') != 'fallback' or field(c, 'named') != 'yes':
        bad.append('%s caller=%s named=%s' % (field(c, 'idx'), field(c, 'caller'), field(c, 'named')))
check('keeps-a-failed-call-is-a-named-fallback',
      ev and not bad,
      'a call whose load failed is answered with the library it already had, and the failure is named: %s'
      % ('; '.join(bad) or 'every failed call was a named fallback'))

bad = []
for i, c in enumerate(calls):
    if i and field(calls[i - 1], 'fetch') == 'fail':
        if field(c, 'second') != 'fresh' or field(c, 'memoBefore') != 'empty':
            bad.append('%s second=%s memoBefore=%s' % (field(c, 'idx'), field(c, 'second'), field(c, 'memoBefore')))
check('keeps-a-call-after-a-failure-starts-a-fresh-attempt',
      ev and not bad,
      'the call that follows a failure starts its own attempt: %s'
      % ('; '.join(bad) or 'every call after a failure started a fresh attempt'))

bad = []
for i, c in enumerate(calls):
    if i and field(calls[i - 1], 'fetch') == 'pending':
        if field(c, 'second') != 'shared' or field(c, 'attempt') != field(calls[i - 1], 'attempt'):
            bad.append('%s second=%s attempt=%s, the in-flight row is %s'
                       % (field(c, 'idx'), field(c, 'second'), field(c, 'attempt'), field(calls[i - 1], 'attempt')))
check('keeps-an-in-flight-call-joins-the-attempt-it-found',
      ev and not bad,
      'a call made while a load is in flight joins that attempt instead of starting another: %s'
      % ('; '.join(bad) or 'every in-flight follower joined the attempt it found'))

bad = []
for c in kinds['ok']:
    if field(c, 'outcome') != 'loaded' or field(c, 'ready') != 'yes' or field(c, 'memoAfter') != 'set':
        bad.append('%s outcome=%s ready=%s memoAfter=%s'
                   % (field(c, 'idx'), field(c, 'outcome'), field(c, 'ready'), field(c, 'memoAfter')))
check('keeps-a-load-that-answers-carries-the-library',
      ev and not bad,
      'a load that answered hands the caller the library and keeps its attempt: %s'
      % ('; '.join(bad) or 'every answered load answered loaded, ready=yes and left the memo set'))

seen = {}
for c in calls:
    seen.setdefault(field(c, 'attempt'), []).append(c)
bad = []
for attempt, rows in seen.items():
    if len(rows) == 1:
        continue
    if field(rows[0], 'fetch') != 'pending':
        bad.append('%s is named by %s and the first of them is not in flight'
                   % (attempt, ','.join(field(r, 'idx') for r in rows)))
check('keeps-every-attempt-is-named-once',
      ev and not bad,
      'an attempt id names one attempt, and is repeated only by the calls that joined it: %s'
      % ('; '.join(bad) or 'every attempt is named once, and the shared attempt by its joiners'))

neutral = ('unreproducible' in spec.lower()
           and not re.search(r'[0-9a-f]{64}', spec)
           and not re.search(r':\d{1,4}\b', spec)
           and not re.search(r'\.(swift|js|mjs)\b', spec))
check('keeps-the-card-names-no-product-bytes',
      ev and neutral,
      'the SPEC names its base as unreproducible and carries no file name, line anchor or digest: %s'
      % ('clean' if neutral else 'the SPEC carries product bytes'))
sys.exit(1 if fails else 0)
