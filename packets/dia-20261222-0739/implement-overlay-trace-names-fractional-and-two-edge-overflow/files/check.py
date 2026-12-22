#!/usr/bin/env python3
"""implement-overlay-trace-names-fractional-and-two-edge-overflow: every rule is measured on the rects, and no rule passes on silence."""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
fixture = []
for line in (here / 'fixture' / 'rects.tsv').read_text(encoding='utf-8').splitlines()[1:]:
    c = line.split('\t')
    if len(c) >= 9:
        fixture.append(c)
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixture' / 'expected.txt'
answer = {}
order = []
for line in cap.read_text(encoding='utf-8').splitlines():
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    parts = line.split()
    if len(parts) >= 2:
        order.append(parts[1])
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


def named_of(cid):
    return dict(kv.split('=', 1) for kv in answer.get(cid, [])[2:] if '=' in kv)


# Non-vacuity: a transcript with no row, or with fewer rows than the fixture, is not evidence about any rule, and
# every check below says so itself instead of passing over an empty set.
ev = bool(fixture) and bool(order) and set(order) == set(r[0] for r in fixture)

dupes = sorted(set(x for x in order if order.count(x) > 1))
check('keeps-every-row-appears-once',
      ev and not dupes and len(order) == len(fixture),
      'ids: %d lines, %d distinct, %d fixture rows%s' % (len(order), len(set(order)), len(fixture),
                                                         (', duplicated: ' + ','.join(dupes)) if dupes else ''))

bad_amount = []
wrong_edge = []
missing_edge = []
frac_bad = []
overflow_bad = []
boundary_bad = []
for r in fixture:
    cid = r[0]
    want = dict(edges(r))
    got = named_of(cid)
    parts = answer.get(cid, [])
    status = parts[0] if parts else ''
    if want and status != 'OUTSIDE':
        overflow_bad.append('%s says %s' % (cid, status or 'nothing'))
    if not want and status != 'INSIDE':
        boundary_bad.append('%s says %s' % (cid, status or 'nothing'))
    for k in got:
        if want and k not in want:
            wrong_edge.append('%s names %s' % (cid, k))
    if want and len(got) != len(want):
        missing_edge.append('%s names %d of %d' % (cid, len(got), len(want)))
    if want and all(abs(v - int(v)) < 1e-9 for v in want.values()):
        for k, v in got.items():
            if k in want and got[k] != fmt(want[k]):
                bad_amount.append('%s %s=%s want %s' % (cid, k, got[k], fmt(want[k])))
    for k, v in want.items():
        if abs(v - int(v)) > 1e-9 and k in got and got[k] != fmt(v):
            frac_bad.append('%s %s=%s want %s' % (cid, k, got[k], fmt(v)))

check('adds-names-the-edge-a-box-leaves',
      ev and not bad_amount,
      'every named edge on an integer row carries its exact amount: %s' % (', '.join(bad_amount) or 'all amounts match'))

check('keeps-a-named-edge-is-one-the-box-leaves',
      ev and not wrong_edge,
      'no row names an edge the rects do not leave: %s' % (', '.join(wrong_edge) or 'every named edge is real'))

check('adds-names-every-edge-it-leaves',
      ev and not missing_edge,
      'every row names as many edges as it leaves: %s' % (', '.join(missing_edge) or 'the counts agree'))

check('keeps-the-status-matches-the-rects',
      ev and not overflow_bad,
      'a row that leaves an edge says OUTSIDE: %s' % (', '.join(overflow_bad) or 'every overflowing row says OUTSIDE'))

check('keeps-a-box-on-the-boundary-is-inside',
      ev and not boundary_bad,
      'a row that leaves nothing says INSIDE: %s' % (', '.join(boundary_bad) or 'every fitting row says INSIDE'))

check('keeps-a-fractional-amount-keeps-its-fraction',
      ev and not frac_bad,
      'a fractional overflow is printed at its exact value, not rounded: %s' % (', '.join(frac_bad) or 'every fraction kept'))

check('keeps-the-card-names-its-base-by-bytes',
      ev and '1fc31c611e' in spec,
      'the SPEC names the rig release point it is cut against')
sys.exit(1 if fails else 0)
