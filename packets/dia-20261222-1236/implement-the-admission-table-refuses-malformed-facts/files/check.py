#!/usr/bin/env python3
"""implement-the-admission-table-refuses-malformed-facts: the admission table, and the difference between the answers the base gives today and the answers the change owes.

The card measures one capture against the table the card carries. A capture names its phase and prints one ROW line per
table row; the phase decides which column of the table the answer is compared with.
"""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
table_path = here / 'table.tsv'
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'after.txt'
fails = 0

RULES = ['admitted', 'container-not-admitted', 'video-codec-not-admitted', 'video-count', 'audio-count',
         'muxed-audio-profile', 'other-streams', 'scheme-missing', 'scheme-not-admitted',
         'malformed-name', 'malformed-count']


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


# One place a capture line is read: its fields, and each field the line carries more than once. A repeated field is
# recorded before any value is compared, so a line is never decided by whichever copy the reader meets last.
def parse(line):
    fields, twice = {}, []
    for token in line.split()[1:]:
        key, _, value = token.partition('=')
        if key in fields:
            twice.append(key)
        fields[key] = value
    return fields, twice


rows = [l.rstrip('\n').split('\t') for l in table_path.read_text(encoding='utf-8').splitlines() if l.strip()]
head = rows[0]
body = [dict(zip(head, r)) for r in rows[1:]]

text = cap.read_text(encoding='utf-8')
lines = [l.strip() for l in text.splitlines() if l.strip() and not l.startswith('#')]
phase_lines = [l for l in lines if l.startswith('PHASE ')]
evidence = [l for l in lines if l.startswith('EVIDENCE ')]
row_lines, repeated = [], []
for line in lines:
    if line.startswith('ROW '):
        fields, twice = parse(line)
        row_lines.append(fields)
        if twice:
            repeated.append('%s carries %s twice'
                            % (fields.get('id') or 'the line at position %d' % len(row_lines), ', '.join(twice)))

phase = phase_lines[0].split()[1] if len(phase_lines) == 1 else ''
check('keeps-the-capture-names-its-phase',
      phase in ('before', 'after'),
      'the capture says which of the two answer sets it is: %s'
      % ('phase=%s' % phase if phase else 'no single PHASE line'))

declared = None
if evidence:
    try:
        declared = int(evidence[0].split('rows=', 1)[1].split()[0])
    except (IndexError, ValueError):
        declared = None
check('keeps-the-capture-carries-its-own-evidence',
      declared == len(row_lines) and declared == len(body) and declared > 0,
      'the capture declares its own row count and the table carries the same number: %s'
      % ('no EVIDENCE row' if not evidence
         else 'declared=%s capture_rows=%d table_rows=%d' % (declared, len(row_lines), len(body))))

ids_table = [r['row'] for r in body]
ids_cap = [c.get('id') or '' for c in row_lines]
check('keeps-every-row-in-the-table-is-in-the-capture',
      sorted(ids_table) == sorted(ids_cap),
      'the capture carries one line for each table row and no other: %s'
      % ('missing %s; extra %s' % (sorted(set(ids_table) - set(ids_cap)), sorted(set(ids_cap) - set(ids_table)))
         if sorted(ids_table) != sorted(ids_cap) else '%d rows on both sides' % len(ids_table)))

check('keeps-each-field-is-carried-once',
      not repeated,
      'a line carries each field once, so no field is decided by whichever copy is read last: %s'
      % ('; '.join(repeated) or 'each field is carried once in each line'))

by_id = {}
for c in row_lines:
    by_id.setdefault(c.get('id') or '', c)
bad = []
for r in body:
    got = by_id.get(r['row'])
    if got is None:
        continue          # a row the capture does not carry is the id rule's finding, not this one's
    want = r['rule_today'] if phase == 'before' else r['rule_after']
    if got.get('rule') != want:
        bad.append('%s answered %s, the table says %s' % (r['row'], got.get('rule') or 'nothing', want))
    if got.get('verdict') != r['verdict']:
        bad.append('%s is %s, the table says %s' % (r['row'], got.get('verdict') or 'nothing', r['verdict']))
check('keeps-each-row-names-the-tables-rule',
      phase in ('before', 'after') and not bad,
      'each row answers the rule the table gives it for this phase: %s'
      % ('; '.join(bad) or 'every row answered the table'))

bad = []
for r in body:
    differs = r['rule_today'] != r['rule_after']
    if differs and r['status'] != 'missing':
        bad.append('%s answers two different rules and is not marked missing' % r['row'])
    if not differs and r['status'] != 'today':
        bad.append('%s answers one rule in both phases and is marked %s' % (r['row'], r['status']))
check('keeps-the-table-marks-a-row-missing-exactly-where-the-answers-differ',
      not bad,
      'the missing mark is the difference between the two answers, not a claim beside it: %s'
      % ('; '.join(bad) or 'every mark follows from the two answers'))

seen_ids, seen_inputs, bad = set(), {}, []
inputs = ['container', 'videoCodec', 'videoCount', 'audioCount', 'otherCount', 'subtitleCount', 'audioCodec', 'source', 'url']
for r in body:
    if r['row'] in seen_ids:
        bad.append('%s appears twice' % r['row'])
    seen_ids.add(r['row'])
    key = tuple(r[k] for k in inputs)
    if key in seen_inputs:
        bad.append('%s carries the same inputs as %s' % (r['row'], seen_inputs[key]))
    seen_inputs[key] = r['row']
check('keeps-the-table-has-no-row-twice',
      not bad,
      'one row per fact: a table with two answers for one input settles nothing: %s'
      % ('; '.join(bad) or '%d rows, %d distinct input sets' % (len(body), len(seen_inputs))))

used = {r['rule_today'] for r in body} | {r['rule_after'] for r in body}
bad = sorted(used - set(RULES))
check('keeps-every-rule-the-table-uses-is-one-the-spec-names',
      not bad,
      'the table uses the SPEC\'s rule names and no others: %s'
      % ('not named by the SPEC: %s' % ', '.join(bad) if bad else 'the table uses %d of the %d rule names' % (len(used), len(RULES))))

stated = re.search(r'rows=(\d+) today=(\d+) missing=(\d+)', spec)
want = (len(body), sum(1 for r in body if r['status'] == 'today'), sum(1 for r in body if r['status'] == 'missing'))
ok = bool(stated) and tuple(int(x) for x in stated.groups()) == want
check('keeps-the-counts-are-the-specs',
      ok,
      'the SPEC states the counts the table carries: %s'
      % ('the SPEC states rows=%s today=%s missing=%s, the table has rows=%d today=%d missing=%d' % (stated.groups() + want)
         if not ok else 'rows=%d today=%d missing=%d' % want))

NEUTRAL = [r'[A-Za-z][A-Za-z0-9_-]*-mac', r':\d{1,4}\b', r'\.(swift|js|mjs)\b', r'\b[0-9a-f]{40}\b', r'\b[0-9a-f]{64}\b', r'kind\s*=', r'integrity\s*==']
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
