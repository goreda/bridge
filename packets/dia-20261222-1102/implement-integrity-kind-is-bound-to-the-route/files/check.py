#!/usr/bin/env python3
"""implement-integrity-kind-is-bound-to-the-route: the capture must show the preparation seam - which route a source took,
which integrity label came back, and what the seam answered."""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
evidence = [l for l in lines if l.startswith('EVIDENCE ')]
binds = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('BIND ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def f(row, key):
    return row.get(key) or ''


binding = binds[0] if binds else {}
ev = bool(evidence) and bool(binds) and len(calls) > 0
declared = None
if evidence:
    try:
        declared = int(evidence[0].split('rows=', 1)[1].split()[0])
    except (IndexError, ValueError):
        declared = None
accepted = [c for c in calls if f(c, 'verdict') == 'accepted']
refused = [c for c in calls if f(c, 'verdict') == 'refused']
check('keeps-the-capture-carries-its-own-evidence',
      ev and declared == len(calls) and accepted and refused and len(binding) >= 2,
      'the capture declares which label each route produces, its own row count, and carries an accepted and a refused call: %s'
      % ('no EVIDENCE or BIND line' if not ev
         else ('declared %s rows, %d CALL lines' % (declared, len(calls)) if declared != len(calls)
               else 'declared=%d calls=%d accepted=%d refused=%d bindings=%d'
                    % (declared, len(calls), len(accepted), len(refused), len(binding)))))

bad = []
for c in accepted:
    route = f(c, 'route')
    if route not in binding:
        bad.append('%s route=%s is not a route the capture binds' % (f(c, 'idx'), route))
    elif f(c, 'integrity') != binding[route]:
        bad.append('%s route=%s accepted integrity=%s' % (f(c, 'idx'), route, f(c, 'integrity')))
check('keeps-an-accepted-preparation-names-the-integrity-its-route-produces',
      ev and not bad,
      'a preparation the seam accepted carries the label its own route produces: %s'
      % ('; '.join(bad) or 'every accepted row carries its route\'s label'))

bad = []
for c in refused:
    route = f(c, 'route')
    if route not in binding:
        bad.append('%s route=%s is not a route the capture binds' % (f(c, 'idx'), route))
    elif f(c, 'integrity') == binding[route]:
        bad.append('%s refused a label its own route produces (%s)' % (f(c, 'idx'), f(c, 'integrity')))
    elif f(c, 'saw') != f(c, 'integrity'):
        bad.append('%s saw=%s, integrity=%s' % (f(c, 'idx'), f(c, 'saw'), f(c, 'integrity')))
check('keeps-a-refusal-names-the-label-it-saw',
      ev and not bad,
      'a refused preparation is refused for the label it saw, and that label is written down: %s'
      % ('; '.join(bad) or 'every refusal names the label it saw'))

seen = set(f(c, 'route') for c in calls)
missing = sorted(r for r in binding if r not in seen)
check('keeps-every-route-has-its-own-row',
      ev and not missing,
      'each route the capture binds is carried by a row of its own: %s'
      % ('the capture has no row for %s' % ','.join(missing) if missing
         else ','.join('%s=%d' % (r, sum(1 for c in calls if f(c, 'route') == r)) for r in sorted(binding))))

# The card's own neutrality, measured as shapes rather than as names: a label shaped like the product's labels, a line
# anchor, a source file name, a commit or blob digest, and a code assignment or comparison. None of these patterns writes a
# product name, so this file carries no identity of its own.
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
