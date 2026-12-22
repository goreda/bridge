#!/usr/bin/env python3
"""implement-overlay-trace-names-fractional-and-two-edge-overflow: which edge a box leaves, how much, every edge named, a touching boundary inside, fractions kept."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
rows = []
for line in (here / 'fixture' / 'rects.tsv').read_text(encoding='utf-8').splitlines()[1:]:
    c = line.split('	')
    if len(c) >= 9:
        rows.append(c)
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixture' / 'expected.txt'
answer = {}
for line in cap.read_text(encoding='utf-8').splitlines():
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    parts = line.split()
    answer[parts[1]] = parts
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def fmt(v):
    return ('%d' % v) if abs(v - int(v)) < 1e-9 else ('%s' % ('%.2f' % v).rstrip('0').rstrip('.'))


def edges(r):
    bx, by, bw, bh = [float(x) for x in r[1:5]]
    sx, sy, sw, sh = [float(x) for x in r[5:9]]
    out = []
    if bx < sx: out.append(('left', sx - bx))
    if by < sy: out.append(('top', sy - by))
    if bx + bw > sx + sw: out.append(('right', (bx + bw) - (sx + sw)))
    if by + bh > sy + sh: out.append(('bottom', (by + bh) - (sy + sh)))
    return out


named = {}
for r in rows:
    named[r[0]] = dict(kv.split('=', 1) for kv in answer.get(r[0], [])[2:] if '=' in kv)

bad_amount = []
missing_edge = []
for r in rows:
    want = dict(edges(r))
    got = named.get(r[0], {})
    if not want:
        continue
    for k, v in got.items():
        if k not in want or v != fmt(want[k]):
            bad_amount.append('%s %s=%s' % (r[0], k, v))
    for k in want:
        if k not in got:
            missing_edge.append('%s %s' % (r[0], k))

check('adds-names-the-edge-a-box-leaves',
      not bad_amount,
      'every named edge carries the amount the rects give it: %s' % (', '.join(bad_amount) or 'all amounts match'))

check('adds-names-every-edge-it-leaves',
      not missing_edge,
      'every edge the box leaves is named: %s' % (', '.join(missing_edge) or 'every edge named'))

check('keeps-a-box-on-the-boundary-is-inside',
      answer.get('touch-right-exactly', [''])[0] == 'INSIDE',
      'a box that touches the right edge exactly is inside: %s' % ' '.join(answer.get('touch-right-exactly', [])))

check('keeps-a-box-that-fits-is-inside',
      answer.get('0039-zoom-rail-centred', [''])[0] == 'INSIDE',
      'the centred rail fits and says INSIDE: %s' % ' '.join(answer.get('0039-zoom-rail-centred', [])))

frac = [('pip-exit-right', 'right'), ('windowed-restore-bottom', 'bottom'), ('two-edge-left-bottom', 'left')]
kept = all('.' in named.get(i, {}).get(k, '') for i, k in frac)
check('keeps-a-fractional-amount-keeps-its-fraction',
      kept,
      'the fractional amounts keep their fraction, not a rounded integer')

check('keeps-the-card-names-its-base-by-bytes',
      '1fc31c611e' in spec,
      'the SPEC names the rig release point it is cut against')
sys.exit(1 if fails else 0)
