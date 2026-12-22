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


# The four guards the product refuses at. `header` is not one of them: measured at the base bytes, a payload with no
# usable Format line is parsed with the default Format the decoder adds, so this card claims that behaviour instead of
# a refusal that never fires (main, 2026-12-22 08:27; the product-side item - the default is unnamed - is not this card).
PACKET_CASES = ['textFieldNotLastOrRepeated', 'moreThanOneEvent', 'fieldCountMismatch(5)', 'reparseNotOneCue']
ORDER = ['notUTF8', 'textFieldNotLastOrRepeated', 'moreThanOneEvent', 'fieldCountMismatch', 'reparseNotOneCue']
refused = [c for c in calls if c.get('outcome') == 'refused']
parsed = [c for c in calls if c.get('outcome') == 'parsed']
header = [c for c in calls if 'header' in (c.get('violates') or '').split(',')]
reasons = [c.get('reason', '') for c in refused if c.get('reason') != 'notUTF8']

# The evidence condition: the capture carries the whole protocol - nine calls, six refusals, the payload without a
# Format line and a clean one. A capture that carries less is red on every rule below, not green on the rules it did
# not have to test. Until 2026-12-22 this file wrapped each rule in a helper that answered True whenever `ev` was
# false, so a partial or empty capture came back with five greens and one red: a green about nothing.
ev = len(calls) >= 9 and len(refused) >= 6 and len(parsed) >= 2 and bool(header)


check('keeps-the-capture-carries-its-own-evidence', ev,
      'calls=%d refused=%d parsed=%d header=%d' % (len(calls), len(refused), len(parsed), len(header)))

check('adds-the-ass-refusals-have-their-own-cases',
      ev and set(reasons) == set(PACKET_CASES) and len(reasons) >= len(PACKET_CASES),
      'the four packet guards answer four distinct cases and no other: %s' % ','.join(sorted(set(reasons))))

check('keeps-the-shipped-read-answers-nil',
      ev and all(c.get('shipped') == 'nil' for c in refused)
              and all(c.get('shipped') == 'cues(%s)' % c.get('cues', '') for c in parsed),
      'parseASS answers nil for a refusal and the cues for a parsed payload')

MODEL = here / 'model' / 'guards.py'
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

check('keeps-the-guard-order-is-the-shipped-one',
      ev and not order_bad and any(',' in c.get('violates', '') for c in calls) and MODEL.is_file(),
      'the model was run over every payload that breaks two rules and the capture agrees: %s' % (', '.join(order_bad) or 'the shipped order held'))

check('keeps-the-decode-entry-names-ass-refusals',
      ev and all(c.get('checked') == 'assRefused(%s)' % c.get('reason', '') for c in refused if c.get('reason') != 'notUTF8')
              and all(c.get('checked') == 'notUTF8' for c in refused if c.get('reason') == 'notUTF8')
              and all(c.get('checked') == 'assAccepted' for c in parsed),
      'cuesChecked reports assRefused for a packet refusal, keeps the decode entry\'s own notUTF8, and reports '
      'assAccepted for a payload the ASS path parsed')

clean = [c for c in parsed if (c.get('violates') or '') == 'none']
check('keeps-the-clean-payload-parses',
      ev and bool(clean) and (clean[0].get('cues') or '').isdigit() and int(clean[0]['cues']) > 0,
      'a clean payload still parses to its cues')

check('keeps-the-card-names-its-base-by-bytes',
      ev and 'f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
