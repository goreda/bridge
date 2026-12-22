#!/usr/bin/env python3
"""review-the-malformed-fact-precheck: a returned verdict answers the four questions, each with a word, a subject and a sentence.

The card asks for a written verdict, so the device measures the verdict's shape and refuses one that answers three of four
questions, answers with a word outside the three, names nothing, or carries a field twice.
"""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
verdict = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'verdict-template.txt'
lines = [l.strip() for l in verdict.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
fails = 0
QUESTIONS = ['Q1', 'Q2', 'Q3', 'Q4']
WORDS = ('holds', 'does-not-hold', 'unclear')


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def parse(line):
    """The one place a verdict line is read: its fields, and each field the line carries more than once."""
    fields, twice = {}, []
    for token in line.split():
        key, _, value = token.partition('=')
        if key in fields:
            twice.append(key)
        fields[key] = value
    return fields, twice


answers, repeated = [], []
for line in lines:
    q = line.split()[0] if line.split() else ''
    if q not in QUESTIONS:
        repeated.append('a line that answers no question of this card')
        continue
    fields, twice = parse(line)
    answers.append((q, fields))
    if twice:
        repeated.append('%s carries %s twice' % (q, ', '.join(twice)))

seen = [q for q, _ in answers]
check('keeps-the-verdict-answers-each-question',
      sorted(seen) == sorted(QUESTIONS),
      'the verdict answers the four questions, each once: %s'
      % ('missing %s; extra %s' % (sorted(set(QUESTIONS) - set(seen)), sorted(set(seen) - set(QUESTIONS)))
         if sorted(seen) != sorted(QUESTIONS) else 'four of four'))

check('keeps-each-field-is-carried-once',
      not repeated,
      'a line carries each field once, so no field is decided by whichever copy is read last: %s'
      % ('; '.join(repeated) or 'each field is carried once'))

bad = ['%s answers %r' % (q, f.get('answer', '')) for q, f in answers if f.get('answer') not in WORDS]
check('keeps-each-answer-is-one-of-the-three-words',
      not bad,
      'an answer is holds, does-not-hold or unclear, and nothing else: %s'
      % ('; '.join(bad) or 'every answer is one of the three'))

bad = []
for q, f in answers:
    names = (f.get('names') or '').strip()
    if not names:
        bad.append('%s names nothing' % q)
    elif not (re.search(r'\d', names) or re.search(r'malformed-|witness|rule', names)):
        bad.append('%s names %r, which points at no line, rule or witness check' % (q, names))
check('keeps-each-answer-names-what-it-is-about',
      not bad,
      'each answer points at the line, the rule or the witness check it is about: %s'
      % ('; '.join(bad) or 'every answer names its subject'))

bad = ['%s carries no note' % q for q, f in answers if not (f.get('note') or '').strip()]
check('keeps-each-answer-carries-its-note',
      not bad,
      'each answer carries the reviewer\'s sentence: %s'
      % ('; '.join(bad) or 'every answer carries a note'))

NEUTRAL = [r'[A-Za-z][A-Za-z0-9_-]*-mac', r':\d{1,4}\b', r'\.(swift|js|mjs)\b', r'\b[0-9a-f]{40}\b', r'\b[0-9a-f]{64}\b', r'kind\s*=', r'integrity\s*==']
neutral = 'unreproducible' in spec.lower() and not any(re.search(pat, spec) for pat in NEUTRAL)
check('keeps-the-card-names-no-product-bytes',
      neutral,
      'the SPEC names its base as unreproducible and carries no label shape, line anchor, file name or digest: %s'
      % ('clean' if neutral else 'the SPEC carries a product shape'))
sys.exit(1 if fails else 0)
