#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the capture must show the run - which guard fired, what each read answered."""
import pathlib
import subprocess
import sys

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
    """The case a refusal has to answer: the model's guard, and for the field-count guard the number the guard itself
    reported. A count read off the row's own reason would let a wrong number stand as long as it was a number."""
    want = model_case(row)
    if want is None:
        return None, 'the guard model could not answer for violates=%r' % row.get('violates', '')
    if want != 'fieldCountMismatch':
        return want, ''
    fired = row.get('fired', '')
    inner = fired[len('fieldCountMismatch('):-1] if fired.startswith('fieldCountMismatch(') and fired.endswith(')') else ''
    if not inner.isdigit():
        return None, 'the row breaks field-count and its guard reported no count (%r)' % fired
    return 'fieldCountMismatch(%s)' % inner, ''

# The evidence condition: the capture carries the whole protocol - nine calls, six refusals, the payload without a
# Format line and a clean one. A capture that carries less is red on every rule below, not green on the rules it did
# not have to test. Until 2026-12-22 this file wrapped each rule in a helper that answered True whenever `ev` was
# false, so a partial or empty capture came back with five greens and one red: a green about nothing.
ev = len(calls) >= 9 and len(refused) >= 4 and len(parsed) >= 2 and bool(header)


check('keeps-the-capture-carries-its-own-evidence', ev,
      'calls=%d refused=%d parsed=%d header=%d' % (len(calls), len(refused), len(parsed), len(header)))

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
    elif got != want:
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

order_bad = []
for c in calls:
    v = c.get('violates', '')
    if ',' not in v:
        continue
    run = subprocess.run([sys.executable, str(MODEL), v], capture_output=True, text=True)
    want = run.stdout.strip() if run.returncode == 0 else 'MODEL_FAILED'
    if not c.get('fired', '').startswith(want):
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
    expected = 'notUTF8' if want == 'notUTF8' else 'assRefused(%s)' % want
    if c.get('checked') != expected:
        checked_bad.append('%s answers %s, the model says %s' % (c.get('case') or c.get('idx'), c.get('checked'), expected))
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

check('keeps-the-card-names-its-base-by-bytes',
      ev and 'f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
