#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the capture must show the run - which guard fired, what each read answered."""
import pathlib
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


PACKET_CASES = ['headerFormatUnavailable', 'textFieldNotLastOrRepeated', 'moreThanOneEvent',
                'fieldCountMismatch(5)', 'reparseNotOneCue']
ORDER = ['notUTF8', 'headerFormatUnavailable', 'textFieldNotLastOrRepeated', 'moreThanOneEvent',
         'fieldCountMismatch', 'reparseNotOneCue']
refused = [c for c in calls if c.get('outcome') == 'refused']
parsed = [c for c in calls if c.get('outcome') == 'parsed']
reasons = [c.get('reason', '') for c in refused if c.get('reason') != 'notUTF8']

ev = len(calls) >= 9 and len(refused) >= 6 and len(parsed) >= 1


def guarded(ok):
    return (not ev) or ok


check('keeps-the-capture-carries-its-own-evidence', ev,
      'calls=%d refused=%d parsed=%d' % (len(calls), len(refused), len(parsed)))

check('adds-the-ass-refusals-have-their-own-cases',
      guarded(set(reasons) == set(PACKET_CASES) and len(reasons) >= len(PACKET_CASES)),
      'the five packet guards answer five distinct cases and no other: %s' % ','.join(sorted(set(reasons))))

check('keeps-the-shipped-read-answers-nil',
      guarded(all(c.get('shipped') == 'nil' for c in refused)
              and all(c.get('shipped') == 'cues(%s)' % c.get('cues', '') for c in parsed)),
      'parseASS answers nil for a refusal and the cues for a parsed payload')

def first_applicable(violates):
    for rule in ORDER:
        for v in violates.split(','):
            if v == 'utf8' and rule == 'notUTF8': return 'notUTF8'
            if v == 'header' and rule == 'headerFormatUnavailable': return 'headerFormatUnavailable'
            if v == 'text' and rule == 'textFieldNotLastOrRepeated': return 'textFieldNotLastOrRepeated'
            if v == 'two-events' and rule == 'moreThanOneEvent': return 'moreThanOneEvent'
            if v == 'field-count' and rule == 'fieldCountMismatch': return 'fieldCountMismatch'
            if v == 'reparse' and rule == 'reparseNotOneCue': return 'reparseNotOneCue'
    return None

order_bad = []
for c in calls:
    v = c.get('violates', '')
    if ',' not in v:
        continue
    want = first_applicable(v)
    fired = c.get('fired', '')
    if want and not fired.startswith(want):
        order_bad.append('%s fired %s want %s' % (v, fired, want))
check('keeps-the-guard-order-is-the-shipped-one',
      guarded(not order_bad and any(',' in c.get('violates', '') for c in calls)),
      'a payload that breaks two rules is refused by the guard that tests first: %s' % (', '.join(order_bad) or 'the shipped order held'))

check('keeps-the-decode-entry-names-ass-refusals',
      guarded(all(c.get('checked') == 'assRefused(%s)' % c.get('reason', '') for c in refused if c.get('reason') != 'notUTF8')
              and all(c.get('checked') == 'notUTF8' for c in refused if c.get('reason') == 'notUTF8')),
      'cuesChecked reports assRefused for the packet path and keeps the decode entry\'s own notUTF8')

check('keeps-the-clean-payload-parses',
      guarded(bool(parsed) and parsed[0].get('cues', '').isdigit() and int(parsed[0]['cues']) > 0),
      'a clean payload still parses to its cues')

check('keeps-the-card-names-its-base-by-bytes',
      'f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
