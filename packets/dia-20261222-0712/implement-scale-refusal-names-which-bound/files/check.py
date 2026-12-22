#!/usr/bin/env python3
"""implement-scale-refusal-names-which-bound: the target is recomputed from the operands, and every line is held to that number.

Two recorded outputs agreeing with each other is not evidence: they can both be wrong. The capture carries the operands
(current, delta, reset) and the configured limits, and this checker recomputes `reset ? defaultScale : current + delta`,
classifies it against `minScale` and `maxScale`, and compares what the run recorded with the number it derived.
"""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
spec = (here.parent / 'SPEC.md').read_text(encoding='utf-8')
cap = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else here / 'fixture' / 'expected.txt'
lines = [l.strip() for l in cap.read_text(encoding='utf-8').splitlines() if l.strip() and not l.startswith('#')]
calls = [dict(kv.split('=', 1) for kv in l.split()[1:]) for l in lines if l.startswith('CALL ')]
arith = [l for l in lines if l.startswith('ARITHMETIC ')]
limits = {}
for l in lines:
    if l.startswith('LIMITS '):
        limits = dict(kv.split('=', 1) for kv in l.split()[1:])
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


def number(text):
    """The float a capture field carries, or None when it is not a number at all."""
    try:
        return float(text)
    except (TypeError, ValueError):
        return None


def same(a, b):
    """Exact equality that also holds for two non-finite values of the same kind (nan == nan here, and inf == inf)."""
    if a is None or b is None:
        return False
    if a != a or b != b:
        return a != a and b != b
    return a == b


def fmt(v):
    return ('%d' % v) if abs(v - int(v)) < 1e-9 else ('%s' % v)


MIN = number(limits.get('minScale'))
MAX = number(limits.get('maxScale'))
DEFAULT = number(limits.get('defaultScale'))
refused = [c for c in calls if c.get('outcome') == 'refused']
accepted = [c for c in calls if (c.get('outcome') or '').startswith('scale(')]
cases = set(c.get('case', '') for c in calls)
ev = (MIN is not None and MAX is not None and DEFAULT is not None
      and len(calls) >= 5
      and set(['below-minimum', 'above-maximum', 'non-finite-input', 'non-finite-target']) <= cases
      and bool(accepted) and bool(arith))


def derived(row):
    """(target, classification) recomputed from the row's own operands - never read off the row's recorded answer."""
    current, delta, reset = number(row.get('current')), number(row.get('delta')), row.get('reset')
    if current is None or delta is None or reset not in ('0', '1'):
        return None, 'unreadable-operands'
    if current != current or delta != delta or current in (float('inf'), float('-inf')) or delta in (float('inf'), float('-inf')):
        return None, 'nonFiniteInput'
    target = DEFAULT if reset == '1' else current + delta
    if target != target or target in (float('inf'), float('-inf')):
        return target, 'nonFiniteTarget'
    if target < MIN:
        return target, 'belowMinimum'
    if target > MAX:
        return target, 'aboveMaximum'
    return target, 'accepted'


check('keeps-the-capture-carries-every-case', ev,
      'calls=%d cases=%s limits=%s accepted=%d arithmetic=%d'
      % (len(calls), ','.join(sorted(cases)) or 'none', limits or 'none', len(accepted), len(arith)))

target_bad = []
for c in calls:
    want, _kind = derived(c)
    got = number(c.get('target'))
    if _kind == 'nonFiniteInput':
        # the input itself is not a number, so the row records what the call saw; there is no target to recompute
        continue
    if not same(want, got):
        target_bad.append('%s: operands give %s, the row records %s' % (c.get('case'), fmt(want) if want is not None else 'none', c.get('target')))
check('keeps-every-target-is-the-operands-arithmetic',
      ev and not target_bad,
      'every recorded target is the number its own operands give: %s' % (', '.join(target_bad) or 'the arithmetic held'))

case_bad = []
for c in calls:
    want, kind = derived(c)
    reason = c.get('reason', '')
    if kind in ('nonFiniteInput', 'nonFiniteTarget'):
        if reason != kind:
            case_bad.append('%s: operands say %s, the row answers %s' % (c.get('case'), kind, reason))
    elif kind in ('belowMinimum', 'aboveMaximum'):
        inner = reason[len(kind) + 1:-1] if reason.startswith(kind + '(') and reason.endswith(')') else ''
        if not same(number(inner), want):
            case_bad.append('%s: operands say %s(%s), the row answers %s' % (c.get('case'), kind, fmt(want), reason))
    elif kind == 'accepted':
        continue
    else:
        case_bad.append('%s: %s' % (c.get('case'), kind))
check('adds-each-bound-refusal-has-its-own-case',
      ev and not case_bad and len(set(c.get('reason') for c in refused)) >= 3,
      'each refusal answers the case its own operands fall in, and the two bounds are separate cases: %s'
      % (', '.join(case_bad) or ','.join(sorted(set(c.get('reason') for c in refused)))))

# The answer a row gives has to follow its operands: a row whose operands land inside the limits is accepted, and a row
# whose operands land outside them is refused. This is the half a capture can fake by recording one answer twice.
kind_bad = []
for c in calls:
    want, kind = derived(c)
    answered = 'accepted' if (c.get('outcome') or '').startswith('scale(') else ('refused' if c.get('outcome') == 'refused' else 'other')
    if kind == 'accepted' and answered != 'accepted':
        kind_bad.append('%s: operands accept %s, the row answers %s' % (c.get('case'), fmt(want), c.get('outcome')))
    if kind in ('belowMinimum', 'aboveMaximum', 'nonFiniteInput', 'nonFiniteTarget') and answered != 'refused':
        kind_bad.append('%s: operands refuse (%s), the row answers %s' % (c.get('case'), kind, c.get('outcome')))
check('keeps-the-answer-follows-the-operands',
      ev and not kind_bad,
      'every row is accepted or refused as its own operands fall: %s' % (', '.join(kind_bad) or 'the answers follow the operands'))

ship_bad = []
for c in calls:
    want, kind = derived(c)
    shipped = c.get('shipped')
    if kind == 'accepted':
        if not same(number(shipped), want):
            ship_bad.append('%s: operands accept %s, the shipped read answered %s' % (c.get('case'), fmt(want), shipped))
    elif shipped != 'nil':
        ship_bad.append('%s: a refusal, and the shipped read answered %s' % (c.get('case'), shipped))
check('keeps-the-shipped-read-answers-the-recomputed-value',
      ev and not ship_bad,
      'adjustedScale answers the recomputed target when it accepts and nil when it refuses: %s'
      % (', '.join(ship_bad) or 'every shipped answer is the derived one'))

# The number inside `outcome=scale(<n>)` is the answer of the read this card names. It used to be read only as a prefix,
# so a row could carry the recomputed target in `target` and `shipped` - the legacy read - and any other number in the
# named read's own answer.
named_bad = []
for c in calls:
    want, kind = derived(c)
    if kind != 'accepted':
        continue
    o = c.get('outcome') or ''
    inner = o[len('scale('):-1] if o.startswith('scale(') and o.endswith(')') else None
    if inner is None or not same(number(inner), want):
        named_bad.append('%s: operands accept %s, the named read answered %s' % (c.get('case'), fmt(want), o))
check('keeps-the-named-read-answers-the-recomputed-value',
      ev and not named_bad,
      'adjustedScaleOutcome answers the recomputed target, not only a number of the same shape: %s'
      % (', '.join(named_bad) or 'every named answer is the derived one'))

check('keeps-the-accepted-target-is-the-same-arithmetic',
      ev and arith[-1] == 'ARITHMETIC target = reset ? defaultScale : current + delta',
      'the accepted target is the shipped arithmetic, not a clamp')

check('keeps-the-refusal-type-is-named',
      ev and 'ScaleRefusal' in spec and 'adjustedScaleOutcome' in spec,
      'the change names the refusal type and the named read that answers it')

check('keeps-a-refusal-does-not-become-a-value',
      ev and all(c.get('shipped') == 'nil' and not (c.get('outcome') or '').startswith('scale(') for c in refused),
      'no refusal line carries a scale value')

check('keeps-the-card-names-its-base-by-bytes',
      ev and '937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b' in spec,
      'the SPEC names the base file by sha256, not by a version number')
sys.exit(1 if fails else 0)
