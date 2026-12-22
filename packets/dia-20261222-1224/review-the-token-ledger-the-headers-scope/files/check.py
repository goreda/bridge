#!/usr/bin/env python3
"""review-the-token-ledger-the-headers-scope: the capture must show the ledger's chain - the reservation, the start mark, the state the
call starts from, the operation, the answer, and the state the token is left in."""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
evidence = [l for l in lines if l.startswith('EVIDENCE ')]
fails = 0


def parse(line):
    """The one place a CALL row is read: its fields, and every field the row carries more than once. A second
    occurrence is recorded before any value is looked at, so a row is never decided by whichever copy the reader
    meets last, and the rule reaches every field because no field is parsed anywhere else."""
    fields, twice = {}, []
    for token in line.split()[1:]:
        key, _, value = token.partition('=')
        if key in fields:
            twice.append(key)
        fields[key] = value
    return fields, twice


calls = []
repeated = []
for line in lines:
    if line.startswith('CALL '):
        fields, twice = parse(line)
        calls.append(fields)
        if twice:
            repeated.append('%s carries %s twice'
                            % (fields.get('idx') or 'the row at position %d' % len(calls), ', '.join(twice)))

# The table the SPEC states: (operation, start state) -> (answer, state afterwards).
TABLE = {
    ('commit', 'reserved'): ('committed', 'committed'),
    ('commit', 'committed'): ('duplicateToken', 'committed'),
    ('commit', 'released'): ('releasedToken', 'released'),
    ('release', 'reserved'): ('released', 'released'),
    ('release', 'committed'): ('released', 'released'),
    ('release', 'released'): ('duplicateToken', 'released'),
}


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
check('keeps-the-capture-carries-its-own-evidence',
      ev and declared == len(calls) and len(calls) > 0,
      'the capture declares its own row count: %s'
      % ('no EVIDENCE row' if not evidence
         else ('declared %s rows, %d CALL lines' % (declared, len(calls)) if declared != len(calls)
               else 'declared=%d calls=%d' % (declared, len(calls)))))

check('keeps-each-field-is-carried-once',
      ev and not repeated,
      'a row carries each field once, so no field is decided by whichever copy is read last: %s'
      % ('; '.join(repeated) or 'every field is carried once in every row'))

# The occurrence rule is about call rows. The capture's header is metadata: it declares how many rows the capture carries and
# the rule never reads it, so a header that names its count twice is outside this rule and the SPEC has to say so.
spec_lower = spec.lower()
scope = ('the one-occurrence rule covers the call lines' in spec_lower
         and 'the evidence header is metadata' in spec_lower
         and 'the rule does not read it' in spec_lower)
check('keeps-the-scope-sentence-names-the-header',
      ev and scope,
      'the SPEC says which records the occurrence rule covers: %s'
      % ('it names the call lines and puts the header outside the rule' if scope
         else 'the SPEC does not say the header is metadata the rule does not read'))

seen = set((f(c, 'op'), f(c, 'state')) for c in calls)
missing = sorted(pair for pair in TABLE if pair not in seen)
check('keeps-every-call-and-start-state-has-a-row',
      ev and not missing,
      'each call and start state the table names is carried by a row: %s'
      % ('the capture has no row for %s' % ', '.join('%s from %s' % p for p in missing) if missing
         else '%d of %d pairs carried' % (len(TABLE) - len(missing), len(TABLE))))

bad = []
for c in calls:
    pair = (f(c, 'op'), f(c, 'state'))
    if pair not in TABLE:
        bad.append('%s %s from %s is not in the table' % (f(c, 'idx'), pair[0], pair[1]))
    elif f(c, 'answer') != TABLE[pair][0]:
        bad.append('%s %s from %s answered %s' % (f(c, 'idx'), pair[0], pair[1], f(c, 'answer')))
check('keeps-each-answer-is-the-tables',
      ev and not bad,
      'every answer is the answer the table gives for that call and start state: %s'
      % ('; '.join(bad) or 'every row answered the table'))

bad = []
for c in calls:
    pair = (f(c, 'op'), f(c, 'state'))
    if pair not in TABLE:
        bad.append('%s %s from %s is not in the table' % (f(c, 'idx'), pair[0], pair[1]))
    elif f(c, 'after') != TABLE[pair][1]:
        bad.append('%s %s from %s left the token %s' % (f(c, 'idx'), pair[0], pair[1], f(c, 'after')))
check('keeps-the-state-after-is-the-tables',
      ev and not bad,
      'the state the token is left in is the table\'s, so a refusal leaves the state where it was: %s'
      % ('; '.join(bad) or 'every row left the token in the table\'s state'))

bad = []
last = {}
for c in calls:
    res = f(c, 'res')
    if not res:
        bad.append('%s names no reservation' % f(c, 'idx'))
        continue
    if f(c, 'start') == 'yes':
        if res in last:
            bad.append('%s claims the start state for %s, which row %s already started' % (f(c, 'idx'), res, last[res][0]))
    else:
        if res not in last:
            bad.append('%s claims a state for %s with no earlier row' % (f(c, 'idx'), res))
        elif f(c, 'state') != last[res][1]:
            bad.append('%s starts %s from %s, but row %s left it %s' % (f(c, 'idx'), res, f(c, 'state'), last[res][0], last[res][1]))
    last[res] = (f(c, 'idx'), f(c, 'after'))
check('keeps-a-start-claim-needs-no-earlier-transition',
      ev and not bad,
      'a row either declares the start state of a reservation nothing has started, or continues the state the last row left: %s'
      % ('; '.join(bad) or 'every reservation starts once and every later row continues it'))

# A refusal is a fact about a state the chain reached, not a state a row declared. The call it refuses must have been made
# on a reservation that is already in that state: the row carries start=no, so an earlier row of the same reservation left
# the token there. Which route brought it there is the table's business, not this rule's.
bad = []
for c in calls:
    if f(c, 'answer') in ('duplicateToken', 'releasedToken') and f(c, 'start') != 'no':
        bad.append('%s refuses %s on %s from a state the chain never reached (start=%s)'
                   % (f(c, 'idx'), f(c, 'op'), f(c, 'res'), f(c, 'start') or 'missing'))
check('keeps-a-refusal-continues-its-own-chain',
      ev and not bad,
      'a refusal is made about a reservation the chain has already brought to that state: %s'
      % ('; '.join(bad) or 'every refusal continues a chain that reached its state'))

bad = []
for c in calls:
    if f(c, 'start') not in ('yes', 'no'):
        bad.append('%s start=%s' % (f(c, 'idx'), f(c, 'start') or 'missing'))
check('keeps-the-start-mark-is-yes-or-no',
      ev and not bad,
      'the start mark is `yes` or `no` and nothing else: %s'
      % ('; '.join(bad) or 'every start mark is yes or no'))

bad = []
order = {}
for c in calls:
    res = f(c, 'res')
    idx = f(c, 'idx')
    if 'idx' not in c:
        continue
    try:
        n = int(idx)
    except ValueError:
        bad.append('%s carries an idx that is not a number (%r)' % (idx, idx))
        continue
    if res in order and n <= order[res]:
        bad.append('%s idx=%d does not rise inside %s, whose last row was %d' % (idx, n, res, order[res]))
    order[res] = n
check('keeps-the-row-order-is-the-files',
      ev and not bad,
      'file order is the only order, and the row numbers rise inside a reservation: %s'
      % ('; '.join(bad) or 'the row numbers rise inside every reservation'))

NEUTRAL = [r'[A-Za-z][A-Za-z0-9_-]*-mac', r':\d{1,4}\b', r'\.(swift|js|mjs)\b', r'\b[0-9a-f]{40}\b', r'\b[0-9a-f]{64}\b', r'kind\s*=', r'integrity\s*==']
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      ev and neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
