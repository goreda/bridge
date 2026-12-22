#!/usr/bin/env python3
"""implement-witness-meets-the-evidence-threshold: a transcript is evidence only when every case appears, the consumption is real, and the guard order was run."""
import pathlib
import subprocess
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
MODEL = here / 'model' / 'guards.py'
cases = {}
for line in (here / 'fixture' / 'cases.tsv').read_text(encoding='utf-8').splitlines()[1:]:
    c = line.split('\t')
    if len(c) >= 2:
        cases[c[0]] = c[1]
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixture' / 'witness-correct.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
seq = [l for l in lines if l.startswith('SEQ ')]
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


seen = [c.get('case') for c in calls]
served = [c for c in calls if c.get('kind') == 'served']
refused = [c for c in calls if c.get('kind') == 'refused']
consumed = int(seq[-1].split('=')[1]) if seq and seq[-1].split('=')[1].isdigit() else -1
served_consumed = sum(int(c['consumed']) for c in served if c.get('consumed', '').isdigit())

check('keeps-every-case-appears-once',
      bool(cases) and sorted(seen) == sorted(cases) and len(seen) == len(set(seen)),
      'the transcript carries every fixture case exactly once: %d of %d' % (len(set(seen)), len(cases)))

check('keeps-the-sequence-consumption-is-real',
      bool(seq) and consumed > 0 and consumed == served_consumed,
      'SEQ consumed=%d, the served calls consumed %d' % (consumed, served_consumed))

check('keeps-a-refusal-carries-no-identity-and-no-consumption',
      bool(refused) and all(c.get('track') == '-' and c.get('consumed') == '0' for c in refused),
      'every refusal answers track=- and consumed=0')

check('keeps-a-served-call-carries-its-identity-and-consumption',
      bool(served) and all(c.get('track', '-') != '-' and c.get('consumed', '0') != '0' for c in served)
      and len(set(c.get('track') for c in served)) == 1,
      'every served call carries the one stream identity and consumes what it served')

order_bad = []
two_rule = 0
for c in calls:
    v = c.get('violates', '')
    if ',' not in v:
        continue
    two_rule += 1
    run = subprocess.run([sys.executable, str(MODEL), v], capture_output=True, text=True)
    want = run.stdout.strip() if run.returncode == 0 else 'MODEL_FAILED'
    if not c.get('fired', '').startswith(want):
        order_bad.append('%s fired %s, the model says %s' % (v, c.get('fired', ''), want))

check('keeps-the-guard-order-was-run',
      MODEL.is_file() and two_rule >= 2 and not order_bad,
      'the model was run over %d payloads that break two rules: %s' % (two_rule, ', '.join(order_bad) or 'the transcript agrees'))

check('keeps-the-card-names-no-product-file',
      'unreproducible' in spec and 'no product file' in spec,
      'the card opens no product file and says so in its base line')
sys.exit(1 if fails else 0)
