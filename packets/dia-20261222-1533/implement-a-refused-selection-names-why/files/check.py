#!/usr/bin/env python3
"""implement-a-refused-selection-names-why: a returned capture carries the card's count, every check passed, and a name for each check.

The card's payload is private, so the device measures the capture the lab's own test target printed: the count is the
contract and the names are the lab's.
"""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'capture-shape.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
fails = 0
EXPECTED = 8


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def parse(line):
    """The one place a capture line is read: its fields, and each field the line carries more than once."""
    fields, twice = {}, []
    for token in line.split():
        key, _, value = token.partition('=')
        if key in fields:
            twice.append(key)
        fields[key] = value
    return fields, twice


evidence = [l for l in lines if l.startswith('EVIDENCE ')]
checks, repeated = [], []
for line in lines:
    if line.startswith('CHECK '):
        fields, twice = parse(line)
        checks.append(fields)
        if twice:
            repeated.append('%s carries %s twice' % (fields.get('name') or 'the line at position %d' % len(checks), ', '.join(twice)))

declared = None
if evidence:
    try:
        declared = int(evidence[0].split('n=', 1)[1].split()[0])
    except (IndexError, ValueError):
        declared = None
check('keeps-the-capture-carries-the-cards-count',
      declared == EXPECTED and declared == len(checks) and declared > 0,
      "the capture declares the card's count and prints that many checks: %s"
      % ('no EVIDENCE line' if not evidence
         else 'declared=%s lines=%d expected=%d' % (declared, len(checks), EXPECTED)))

bad = ['%s is %s' % (c.get('name') or 'a line', c.get('result') or 'nothing') for c in checks if c.get('result') != 'PASS']
check('keeps-every-check-passed',
      bool(checks) and not bad,
      'every check in the capture passed: %s' % ('; '.join(bad) or '%d of %d passed' % (len(checks), len(checks))))

names = [c.get('name') or '' for c in checks]
bad = []
if any(not x for x in names):
    bad.append('%d check line(s) carry no name' % sum(1 for x in names if not x))
dupes = sorted({x for x in names if x and names.count(x) > 1})
if dupes:
    bad.append('names carried twice: %s' % ', '.join(dupes))
check('keeps-each-check-has-its-own-name',
      not bad,
      'each check carries its own name: %s' % ('; '.join(bad) or '%d distinct names' % len(set(names))))

check('keeps-each-field-is-carried-once',
      not repeated,
      'a line carries each field once, so no field is decided by whichever copy is read last: %s'
      % ('; '.join(repeated) or 'each field is carried once in each line'))

claims = [l for l in lines if l.startswith('CLAIM ')]
claim = parse(claims[0])[0] if len(claims) == 1 else {}
claim_ok = (len(claims) == 1 and claim.get('existing-api') == 'unchanged'
            and claim.get('additions') == 'selectStreamOutcome,registerStreamOutcome,SelectionRefusal,RegistrationRefusal'
            and not parse(claims[0])[1])
check('keeps-the-claim-is-literal-and-falsifiable',
      claim_ok,
      'the capture carries one CLAIM line: the existing public API is unchanged and the additions are the two outcome calls and their two refusal types: %s'
      % ('carried: %s' % claims[0] if len(claims) == 1 else '%d CLAIM line(s)' % len(claims)))

NEUTRAL = [r'[A-Za-z][A-Za-z0-9_-]*-mac', r':\d{1,4}\b', r'\.(swift|js|mjs)\b', r'\b[0-9a-f]{40}\b', r'\b[0-9a-f]{64}\b', r'kind\s*=', r'integrity\s*==']
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
