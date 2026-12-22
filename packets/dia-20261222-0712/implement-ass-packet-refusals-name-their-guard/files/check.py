#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: each ASS guard has its own case, the shipped read still answers nil, the decode entry names the packet refusal."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixtures' / 'correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
order = [l for l in lines if l.startswith('ORDER ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


by_fact = dict((c['fact'], c) for c in calls)
refused = [c for c in calls if c.get('outcome') == 'refused']
parsed = [c for c in calls if c.get('outcome') == 'parsed']
expect = {'header-format': 'headerFormatUnavailable',
          'text-not-last': 'textFieldNotLastOrRepeated',
          'more-than-one-event': 'moreThanOneEvent',
          'field-count-5': 'fieldCountMismatch(5)',
          'reparse-not-one': 'reparseNotOneCue'}

check('adds-the-ass-refusals-have-their-own-cases',
      all(by_fact.get(f, {}).get('reason') == r for f, r in expect.items()),
      'each of the five packet guards answers its own case and the field-count case carries the count it saw')

check('keeps-the-shipped-read-answers-nil',
      all(c.get('shipped') == 'nil' for c in refused)
      and all(c.get('shipped') == 'cues(%s)' % c.get('cues', '') for c in parsed),
      'parseASS answers nil for a refusal and the cues for a parsed payload')

check('keeps-the-shipped-guards-in-place',
      bool(order) and order[-1] == 'ORDER text-not-last < more-than-one-event < field-count',
      'the Text-field rule tests before the one-event rule, and the one-event rule before the field count')

check('keeps-the-decode-entry-names-ass-refusals',
      all(c.get('checked') == 'assRefused(%s)' % c.get('reason', '') for f, c in by_fact.items() if f in expect)
      and by_fact.get('not-utf8', {}).get('checked') == 'notUTF8'
      and by_fact.get('not-utf8', {}).get('reason') == 'notUTF8',
      'cuesChecked reports assRefused for the packet path and keeps the decode entry\'s own notUTF8')

check('keeps-the-refusal-type-is-named',
      'AssPacketRefusal' in spec and 'assRefused(AssPacketRefusal)' in spec,
      'the change names the refusal type and the decode-entry case that carries it')

check('keeps-the-clean-payload-parses',
      bool(parsed) and parsed[0].get('cues', '').isdigit() and int(parsed[0]['cues']) > 0,
      'a clean payload still parses to its cues')

check('keeps-the-card-names-its-base-by-bytes',
      'f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
