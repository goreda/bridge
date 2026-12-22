#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the capture must show the run - which guard fired, what each read answered."""
import pathlib
import subprocess
import sys
import urllib.parse

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


# The four guards this card names, and the case each of them answers. `header` is not one of them: the card holds that a
# payload with no usable Format line is parsed with the default Format the decoder adds, so it claims that behaviour
# instead of a refusal that never fires.
CASE_OF_RULE = {
    'text': 'textFieldNotLastOrRepeated',
    'two-events': 'moreThanOneEvent',
    'field-count': 'fieldCountMismatch',
    'reparse': 'reparseNotOneCue',
    'utf8': 'notUTF8',
}
ARGUMENTLESS = {'textFieldNotLastOrRepeated', 'moreThanOneEvent', 'reparseNotOneCue', 'notUTF8'}


def grammar_ok(value, want):
    """The shape a case may take: an argumentless guard carries its name and nothing else, and the one guard that
    counts carries one number in its parentheses. A fabricated argument on an argumentless guard is not that case.
    The decode wrapper is not read here; the two raw-case rules and the decode rule own it."""
    v = value or ''
    if v.startswith('assRefused(') and v.endswith(')'):
        v = v[len('assRefused('):-1]
    if want in ARGUMENTLESS:
        return v == want
    if want == 'fieldCountMismatch':
        return v.startswith('fieldCountMismatch(') and v.endswith(')') and v[len('fieldCountMismatch('):-1].isdigit()
    return False


refused = [c for c in calls if c.get('outcome') == 'refused']
parsed = [c for c in calls if c.get('outcome') == 'parsed']
# A payload whose header carries no usable Format line: the desk's synthetic capture marks it in `violates`, and a
# capture may name it in `case`. Both are read here.
header = [c for c in parsed
          if 'header' in (c.get('violates') or '').split(',')
          or 'format' in (c.get('case') or '').lower() or 'header' in (c.get('case') or '').lower()]
reasons = [c.get('reason', '') for c in refused if c.get('reason') != 'notUTF8']
MODEL = here / 'model' / 'guards.py'


def model_case(row):
    """The case the guard model answers for the rules this row breaks - never read off the row's own reason."""
    run = subprocess.run([sys.executable, str(MODEL), row.get('violates', '')], capture_output=True, text=True)
    if run.returncode != 0 or not run.stdout.strip():
        return None
    return run.stdout.strip()


def expected_case(row):
    """The case a refusal has to answer: the guard model's answer for the rules this row breaks, by name. The number a
    count-carrying case brings with it is not read here - it is counted from the payload in the field-count rule below,
    because a number taken from the row itself can agree with itself and still be wrong."""
    want = model_case(row)
    if want is None:
        return None, 'the guard model could not answer for violates=%r' % row.get('violates', '')
    return want, ''


def case_name(value):
    """A field's case without the number a count-carrying case carries: `assRefused(fieldCountMismatch(5))` and
    `fieldCountMismatch(5)` both answer `fieldCountMismatch`."""
    v = value or ''
    if v.startswith('assRefused(') and v.endswith(')'):
        v = v[len('assRefused('):-1]
    return v.split('(', 1)[0]


def number_in(value):
    """The number inside a case, or None when the case carries none."""
    v = value or ''
    if v.startswith('assRefused(') and v.endswith(')'):
        v = v[len('assRefused('):-1]
    return v[v.index('(') + 1:-1] if v.endswith(')') and '(' in v else None

# The evidence condition: the capture carries the whole protocol - nine calls, six refusals, the payload without a
# Format line and a clean one. A capture that carries less is red on every rule below, not green on the rules it did
# not have to test. Until 2026-12-22 this file wrapped each rule in a helper that answered True whenever `ev` was
# false, so a partial or empty capture came back with five greens and one red: a green about nothing.
categories = set()
for c in refused:
    categories |= set(r for r in (c.get('violates') or '').split(',') if r)
ev = (len(calls) >= 9 and len(refused) >= 4 and len(parsed) >= 2 and bool(header)
      and set(CASE_OF_RULE) <= categories)


check('keeps-the-capture-carries-its-own-evidence', ev,
      'calls=%d refused=%d parsed=%d header=%d categories=%s'
      % (len(calls), len(refused), len(parsed), len(header), ','.join(sorted(categories)) or 'none'))

# Each refusal names the guard that refused, read off the rule the payload broke: one guard may refuse two different
# payloads, so "no two refusals share a case" is not the rule - the rule is that a refusal's case is the case of the guard
# its own row broke.
# The case is held to the model for every refusal, not only the ones that break a single rule: a row that breaks two
# rules used to be skipped here, so a correct guard beside a wrong reason passed.
case_bad = []
for c in refused:
    want, why = expected_case(c)
    got = c.get('reason', '')
    if why:
        case_bad.append('%s: %s' % (c.get('case') or c.get('idx'), why))
    elif case_name(got) != want:
        case_bad.append('%s breaks %s and answers %s, the model says %s'
                        % (c.get('case') or c.get('idx'), c.get('violates'), got, want))
check('adds-the-ass-refusals-have-their-own-cases',
      ev and not case_bad and len(set(c.get('reason') for c in refused)) >= 3,
      'each refusal answers the case of the guard its row broke, and the capture carries three distinct cases at '
      'least: %s%s' % (','.join(sorted(set(reasons))), ('; ' + '; '.join(case_bad)) if case_bad else ''))

check('keeps-the-shipped-read-answers-nil',
      ev and all(c.get('shipped') == 'nil' for c in refused)
              and all(c.get('shipped') == 'cues(%s)' % c.get('cues', '') for c in parsed),
      'parseASS answers nil for a refusal and the cues for a parsed payload')

# The guard that fired is read off the rules the payload breaks, for every refusal and not only the ones that break two:
# a single-rule row whose fired field named another guard used to pass. The comparison is the case name exactly, not a
# prefix, so a value that merely starts with the model's answer is not that answer.
order_bad = []
for c in refused:
    v = c.get('violates', '')
    run = subprocess.run([sys.executable, str(MODEL), v], capture_output=True, text=True)
    want = run.stdout.strip() if run.returncode == 0 else 'MODEL_FAILED'
    if case_name(c.get('fired')) != want:
        order_bad.append('%s fired %s, the model says %s' % (v, c.get('fired', ''), want))
check('keeps-a-missing-format-parses-with-the-default',
      ev and all(c.get('outcome') == 'parsed' and (c.get('cues') or '').isdigit() and int(c['cues']) > 0
                 and c.get('checked') == 'assAccepted' for c in header),
      'a payload with no usable Format line is parsed with the default Format the decoder adds, and the decode entry '
      'reports assAccepted for it: %s'
      % ', '.join('%s cues=%s checked=%s' % (c.get('violates'), c.get('cues'), c.get('checked')) for c in header))

two_rule = [c for c in calls if ',' in (c.get('violates') or '')]
check('keeps-the-guard-order-is-the-shipped-one',
      ev and not order_bad and bool(two_rule) and MODEL.is_file(),
      'the model was run over every payload that breaks two rules and the capture agrees: %s'
      % (', '.join(order_bad) or ('the shipped order held over %d payloads' % len(two_rule) if two_rule
                                  else 'the capture carries no payload that breaks two rules, so the shipped order is not measured here')))

# The decode entry is held to the model as well, not to the capture's own `reason`: bound to the row's reason, a wrong
# reason and a wrong checked field agreed with each other and both passed.
checked_bad = []
for c in refused:
    want, why = expected_case(c)
    if why:
        checked_bad.append('%s: %s' % (c.get('case') or c.get('idx'), why))
        continue
    got = c.get('checked') or ''
    wrapped = got == 'notUTF8' if want == 'notUTF8' else (
        got.startswith('assRefused(') and got.endswith(')') and case_name(got) == want)
    if not wrapped:
        checked_bad.append('%s answers %s, the decode entry reports assRefused(%s) or notUTF8'
                           % (c.get('case') or c.get('idx'), got, want))
check('keeps-the-decode-entry-names-ass-refusals',
      ev and not checked_bad
      and all(c.get('checked') == 'assAccepted' for c in parsed),
      'cuesChecked reports assRefused for a packet refusal, keeps the decode entry\'s own notUTF8, and reports '
      'assAccepted for a payload the ASS path parsed')

# A clean payload is a parsed row that is not the header-less-Format case: a capture may mark its header cases in `case`
# only, so reading `violates=none` alone could count them as clean and one arm would break two rules.
clean = [c for c in parsed if c not in header]
check('keeps-the-clean-payload-parses',
      ev and bool(clean) and (clean[0].get('cues') or '').isdigit() and int(clean[0]['cues']) > 0,
      'a clean payload still parses to its cues')

# The number a field-count refusal names is the number of fields its payload had, counted from the payload the capture
# carries for that call. The guard's report, the named read's answer and the decode entry's report are each held to that
# count, so a capture cannot pass by agreeing with itself: a wrong number has to disagree with the payload.
payload_of = {}
declared_count = {}
for l in lines:
    if l.startswith('PAYLOAD ') or l.startswith('FIELDS '):
        kv = dict(t.split('=', 1) for t in l.split()[1:] if '=' in t)
        if l.startswith('PAYLOAD '):
            # A payload carries spaces and line breaks that a `KEY=value` token cannot hold, so a capture may write it
            # percent-encoded: decode it here, once, before anything is counted.
            payload_of[kv.get('row')] = urllib.parse.unquote(kv.get('text', ''))
        else:
            declared_count[kv.get('row')] = kv.get('count', '')
count_bad = []
for ordinal, c in enumerate(calls, 1):
    want, why = expected_case(c)
    if want != 'fieldCountMismatch':
        continue
    key = str(c.get('row') or ordinal)   # a capture that numbers its CALL lines keys the evidence by that number
    text = payload_of.get(key)
    declared = declared_count.get(key)
    if text is None:
        count_bad.append('row %s breaks field-count and the capture carries no payload to count' % key)
        continue
    counted = len(text.split(','))
    if declared is None or not declared.isdigit() or int(declared) != counted:
        count_bad.append('row %d: the payload has %d fields and the capture declares %r' % (ordinal, counted, declared))
    for field in ('fired', 'reason', 'checked'):
        value = c.get(field)
        if case_name(value) != want:
            continue  # a wrong case name is the case rule's finding; this rule owns the number
        got = number_in(value)
        if got is not None and not got.isdigit():
            continue  # a malformed argument is the grammar rule's finding
        if got != str(counted):
            count_bad.append('row %d: the payload has %d fields and %s names %s' % (ordinal, counted, field, got))
check('keeps-the-field-count-is-the-count-the-payload-had',
      ev and not count_bad,
      'the count a field-count refusal names is the number of fields the payload had: %s'
      % ('; '.join(count_bad) or 'every report is the counted number'))

# A category is covered when a row carries it and that row's guard is the one that answers: a payload that breaks
# field-count beside a rule that fires first does not cover the field-count guard, and a copy of another row does not
# cover anything new.
winning = {}
for c in refused:
    want, _why = expected_case(c)
    for rule in (c.get('violates') or '').split(','):
        if rule and CASE_OF_RULE.get(rule) == want:
            winning.setdefault(rule, []).append(c.get('case') or c.get('idx'))
missing = sorted(r for r in CASE_OF_RULE if not winning.get(r))
check('keeps-every-category-has-its-own-row',
      ev and not missing,
      'each category is carried by a row whose guard is the one that answers: %s'
      % ('the capture has no such row for %s' % ','.join(missing) if missing
         else ','.join('%s=%d' % (r, len(v)) for r, v in sorted(winning.items()))))

grammar_bad = []
for c in refused:
    want, _why = expected_case(c)
    for field in ('fired', 'reason', 'checked'):
        if case_name(c.get(field)) != want:
            continue  # a wrong case name is the case rule's finding; this rule owns the argument
        if not grammar_ok(c.get(field), want):
            grammar_bad.append('%s %s=%s, and %s takes %s'
                               % (c.get('case') or c.get('idx'), field, c.get(field),
                                  want, 'no argument' if want in ARGUMENTLESS else 'one number'))
check('keeps-a-guard-carries-only-its-own-argument',
      ev and not grammar_bad,
      'every case a row names is the raw case, with its own argument and no other: %s'
      % ('; '.join(grammar_bad) or 'every named case carries exactly its own argument'))

# `fired` and `reason` answer the raw case; the decode entry's `assRefused(..)` wrapper belongs to `checked` alone, whose
# only unwrapped value is `notUTF8`. Each of the two raw fields is held by its own rule, so a wrapper on one of them is
# named as that field's finding and not as the other's.
for field, rule in (('fired', 'keeps-a-fired-case-is-raw'), ('reason', 'keeps-a-reason-case-is-raw')):
    wrapped = []
    for c in refused:
        want, _why = expected_case(c)
        value = c.get(field) or ''
        if case_name(value) == want and value.startswith('assRefused('):
            wrapped.append('%s %s=%s' % (c.get('case') or c.get('idx'), field, value))
    check(rule,
          ev and not wrapped,
          '`%s` answers the raw case, with the decode wrapper on `checked` alone: %s'
          % (field, '; '.join(wrapped) or 'every %s is the raw case' % field))

check('keeps-the-card-names-its-base-by-bytes',
      ev and 'f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
